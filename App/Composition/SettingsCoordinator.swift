import Combine
import Foundation

struct NativeDockApplyOutcome {
    let resolvedDelay: Double
    let error: Error?
}
@MainActor
final class SettingsCoordinator: ObservableObject {
    /// 最近一次系统读取或本 App 成功写入的结果。系统 I/O 在服务的专用队列执行，
    /// 菜单与设置窗口先显示这份缓存，再异步刷新。
    @Published private(set) var launchAtLoginState: LaunchAtLoginState
    private let store: AppSettingsStore
    private let launchAtLoginService: LaunchAtLoginServicing
    private let nativeDockPreferencesService: NativeDockPreferencesServicing
    var layoutSessionBeginHandler: ((TaskbarLayoutKind) -> UInt64)?
    var layoutSessionEndHandler: ((UInt64?) -> Void)?
    var layoutSessionAcceptsHandler: ((UInt64, TaskbarLayoutKind) -> Bool)?
    private var launchRefreshGeneration: UInt64 = 0
    private var nativeDockRefreshGeneration: UInt64 = 0
    private var nativeDockWriteInFlight = false

    init(
        store: AppSettingsStore,
        launchAtLoginService: LaunchAtLoginServicing,
        nativeDockPreferencesService: NativeDockPreferencesServicing
    ) {
        self.store = store
        self.launchAtLoginService = launchAtLoginService
        self.nativeDockPreferencesService = nativeDockPreferencesService
        // **镜像只作首帧种子，不是真值来源。** `SMAppService.mainApp.status` 是 XPC，
        // 放在 init 里同步读会把开销带进每一次界面构造；而每个展示入口（菜单 `menuWillOpen`、
        // 设置窗口 `present()`、`applicationDidBecomeActive`）都会立刻异步刷新，
        // 所以这里读本地镜像只是让第一帧有东西显示。
        //
        // 代价说清楚：用户在系统设置里改过登录项、而本 App 那时没运行的话，首帧勾选可能是错的
        // （`.requiresApproval` 也会先显示成 `.on`），一个刷新周期内自愈。**绝不能**因此
        // 把镜像当成长期真值——`launchAtLoginState` 的写入口只有 `refreshLaunchAtLoginState`
        // 与写成功后的乐观更新两处。
        launchAtLoginState = store.launchAtLogin ? .on : .off

    }

    // MARK: Taskbar height

    func beginTaskbarHeightEditing() -> UInt64? {
        layoutSessionBeginHandler?(.height)
    }

    func endTaskbarHeightEditing(token: UInt64?) {
        guard let token else { return }
        layoutSessionEndHandler?(token)
    }

    func setTaskbarHeight(_ height: DockPanelHeight, token: UInt64? = nil) {
        if let token,
           layoutSessionAcceptsHandler?(token, .height) == false { return }
        guard store.dockPanelHeight != height else { return }
        store.setDockPanelHeight(height)
    }

    func beginWindowLabelWidthEditing() -> UInt64? {
        layoutSessionBeginHandler?(.labelWidth)
    }

    func endWindowLabelWidthEditing(token: UInt64?) {
        guard let token else { return }
        layoutSessionEndHandler?(token)
    }

    func endLayoutEditing() { layoutSessionEndHandler?(nil) }

    func setWindowLabelWidth(_ width: WindowLabelWidth, token: UInt64? = nil) {
        if let token, layoutSessionAcceptsHandler?(token, .labelWidth) == false { return }
        store.setWindowLabelWidth(width)
    }

    func setWindowLabelMode(_ mode: WindowLabelMode) { store.setWindowLabelMode(mode) }

    // MARK: 登录项

    /// 返回 false 表示结果已经过期或任务被取消，调用方不得用它刷新在屏 UI。
    @discardableResult
    func refreshLaunchAtLoginState() async -> Bool {
        launchRefreshGeneration &+= 1
        let generation = launchRefreshGeneration
        let next = await launchAtLoginService.currentState()
        guard !Task.isCancelled, generation == launchRefreshGeneration else { return false }
        if launchAtLoginState != next { launchAtLoginState = next }
        return true
    }

    /// 只有**写成功**才更新本地镜像：镜像存在的意义是「我们以为的状态」，
    /// 写失败时系统那边没变，镜像跟着变会让下次展示说谎。
    func setLaunchAtLogin(_ enabled: Bool) -> Result<Void, Error> {
        launchRefreshGeneration &+= 1
        do {
            try launchAtLoginService.setEnabled(enabled)
            store.setLaunchAtLogin(enabled)
            let optimistic: LaunchAtLoginState = enabled ? .on : .off
            if launchAtLoginState != optimistic { launchAtLoginState = optimistic }
            refreshLaunchAtLoginStateSoon()
            return .success(())
        } catch {
            refreshLaunchAtLoginStateSoon()
            return .failure(error)
        }
    }

    private func refreshLaunchAtLoginStateSoon() {
        Task { @MainActor [weak self] in
            _ = await self?.refreshLaunchAtLoginState()
        }
    }

    func openLoginItemsSettings() {
        launchAtLoginService.openSystemSettings()
    }

    // MARK: 显隐快捷键


    // MARK: 系统 Dock

    func shouldPromptNativeDockRestoreOnQuit() async -> Bool {
        let canWrite = nativeDockPreferencesService.isAvailable
        let suppressPrompt = store.suppressQuitRestorePrompt
        let state = canWrite && !suppressPrompt ? await nativeDockPreferencesService.currentAutohideState() : nil
        return AutoHideToggleMenuModel.shouldPromptNativeDockRestoreOnQuit(
            canWriteDockPreferences: canWrite,
            suppressPrompt: suppressPrompt,
            dockState: state
        )
    }

    /// 只改本地镜像让 UI 对齐系统真值，**绝不反向应用**——展示一次设置界面
    /// 不该招来一次 `killall Dock`。写入期间不发起竞争读取；迟到的旧读取由代次丢弃。
    /// 返回 false 表示本次结果未被接受，调用方不得据此刷新在屏 UI。
    @discardableResult
    func reconcileNativeDockMirror() async -> Bool {
        guard !nativeDockWriteInFlight else { return false }
        nativeDockRefreshGeneration &+= 1
        let generation = nativeDockRefreshGeneration
        let state = await nativeDockPreferencesService.currentAutohideState()
        guard !Task.isCancelled,
              !nativeDockWriteInFlight,
              generation == nativeDockRefreshGeneration else { return false }
        _ = reconcileNativeDockMirror(using: state)
        return true
    }

    @discardableResult
    private func reconcileNativeDockMirror(using state: NativeDockAutohideState?) -> Double {
        guard let state else {
            // 读不到系统真值（沙箱等）时保持镜像不动，调用方按当前镜像继续。
            return store.nativeDockAutoHideDelay
        }
        if let target = AutoHideToggleMenuModel.reconciledStoreDelay(
            systemEnabled: state.enabled,
            systemDelay: state.delay,
            currentStoreDelay: store.nativeDockAutoHideDelay
        ) {
            store.setNativeDockAutoHideDelay(target)
        }
        return store.nativeDockAutoHideDelay
    }

    func applyNativeDock(target: Double) async -> NativeDockApplyOutcome {
        await applyNativeDock(recommendations: NativeDockRecommendations(
            autoHideDelay: target,
            minimizeEffectScale: false,
            minimizeIntoAppIcon: false,
            disableAttentionBounce: false
        ))
    }

    /// 引导那一屏的批量写入。**四象限回读只对 `autohide` 那一半负责**：只勾了 autohide 以外几项时
    /// 一次系统状态都不读、镜像一个字不动——没动 autohide 就没有「写完之后它变成什么」可解析。
    func applyNativeDock(recommendations: NativeDockRecommendations) async -> NativeDockApplyOutcome {
        await writeNativeDock(autohideTarget: recommendations.autoHideDelay) {
            try nativeDockPreferencesService.apply(recommendations: recommendations)
        }
    }

    func restoreNativeDockAutohide() async -> NativeDockApplyOutcome {
        await writeNativeDock(autohideTarget: AppSettingsStore.neverHideDelay) {
            try await nativeDockPreferencesService.restoreAutohideToSystemDefault()
        }
    }

    /// For autohide writes, reread the system state to derive `previous` instead of taking it
    /// from the UI: users can change it at any time with ⌥⌘D or in System Settings.
    /// Return errors without showing an alert; presentation belongs to the caller.
    private func writeNativeDock(
        autohideTarget: Double?,
        write: () async throws -> Void
    ) async -> NativeDockApplyOutcome {
        guard nativeDockPreferencesService.isAvailable else {
            return NativeDockApplyOutcome(
                resolvedDelay: store.nativeDockAutoHideDelay,
                error: NativeDockPreferencesError.sandboxed
            )
        }
        guard !nativeDockWriteInFlight else {
            return NativeDockApplyOutcome(
                resolvedDelay: store.nativeDockAutoHideDelay,
                error: NativeDockPreferencesError.writeInProgress
            )
        }

        nativeDockWriteInFlight = true
        nativeDockRefreshGeneration &+= 1
        defer { nativeDockWriteInFlight = false }

        var previous: Double?
        if autohideTarget != nil {
            let previousState = await nativeDockPreferencesService.currentAutohideState()
            previous = reconcileNativeDockMirror(using: previousState)
        }

        var writeError: Error?
        do {
            try await write()
        } catch {
            writeError = error
        }

        guard let target = autohideTarget, let previous else {
            return NativeDockApplyOutcome(resolvedDelay: store.nativeDockAutoHideDelay, error: writeError)
        }

        let readback = await nativeDockPreferencesService.currentAutohideState()
        let resolved = AutoHideToggleMenuModel.resolvedStoreDelay(
            writeSucceeded: writeError == nil,
            systemState: readback,
            target: target,
            previous: previous
        )
        store.setNativeDockAutoHideDelay(resolved)
        return NativeDockApplyOutcome(resolvedDelay: resolved, error: writeError)
    }

    func openNativeDockSettings() -> Bool {
        nativeDockPreferencesService.openSystemSettings()
    }

    // MARK: 检查更新

    /// 版本行同时给菜单和设置窗口用。发布后主线不 bump 版本号，光看数字分不出开发构建和
    /// 用户装的包，所以把来源一并显示出来（判定在纯 `BuildProvenance` 里，有单测）。
    var versionTitle: String? {
        let info = Bundle.main.infoDictionary
        #if DEBUG
        let isDebugBuild = true
        #else
        let isDebugBuild = false
        #endif
        return BuildProvenance.versionTitle(
            version: info?["CFBundleShortVersionString"] as? String,
            build: info?["CFBundleVersion"] as? String,
            isDebugBuild: isDebugBuild,
            bundlePath: Bundle.main.bundleURL.path
        )
    }
}
