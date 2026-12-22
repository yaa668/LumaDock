import AppKit
import ApplicationServices
import Foundation
import OSLog
import os.lock

/// SkyLight 的空间布局读取。`Docs/05` 实测单次 `SLSCopyManagedDisplaySpaces` 约 0.132ms，
/// 可以放在事件路径上；这里只在空间/屏幕变化时读，频率远低于此。
///
/// **显示器必须按 `CGDisplayCreateUUIDFromDisplayID` 的 UUID 匹配，不能按数组顺序**
/// （`Docs/05` 明文，多屏下顺序不稳）。
/// （`PanelCoordinator` 的「常驻所有桌面」成员资格修复是第二个消费者，故不再是 private。）
enum ManagedSpaceLayoutReader {
    private typealias MainConnectionIDFn = @convention(c) () -> Int32
    private typealias CopySpacesFn = @convention(c) (Int32) -> CFArray?

    private static let symbols: (cid: Int32, copy: CopySpacesFn)? = {
        guard let handle = dlopen(
            "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight",
            RTLD_LAZY
        ),
            let cidSym = dlsym(handle, "SLSMainConnectionID"),
            let copySym = dlsym(handle, "SLSCopyManagedDisplaySpaces")
        else { return nil }
        let cid = unsafeBitCast(cidSym, to: MainConnectionIDFn.self)()
        return (cid, unsafeBitCast(copySym, to: CopySpacesFn.self))
    }()

    // 同样的 NSScreen→UUID 逻辑在 `DisplayIdentity.uuidString(for:)` 还有一份（固定到某屏用）；
    // 本文件细节被规则冻结，刻意不共享实现，改一边记得看另一边。
    static func displayUUIDString(for screen: NSScreen) -> String? {
        guard let number = screen.deviceDescription[
            NSDeviceDescriptionKey("NSScreenNumber")
        ] as? NSNumber else { return nil }
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(CGDirectDisplayID(number.uint32Value))
        else { return nil }
        return CFUUIDCreateString(nil, uuid.takeRetainedValue()) as String?
    }

    static func layout(forDisplayUUID uuid: String) -> SpaceLayoutSnapshot? {
        guard let symbols,
              let displays = symbols.copy(symbols.cid) as? [[String: Any]] else { return nil }
        for display in displays {
            guard display["Display Identifier"] as? String == uuid,
                  let spaces = display["Spaces"] as? [[String: Any]],
                  let current = display["Current Space"] as? [String: Any],
                  let currentID = spaceID(current) else { continue }
            var ordered: [Int] = []
            var fullscreen: Set<Int> = []
            for space in spaces {
                guard let id = spaceID(space) else { continue }
                ordered.append(id)
                if space["type"] as? Int == SpaceLayoutSnapshot.fullscreenSpaceType {
                    fullscreen.insert(id)
                }
            }
            guard !ordered.isEmpty else { return nil }
            return SpaceLayoutSnapshot(
                orderedSpaceIDs: ordered,
                fullscreenSpaceIDs: fullscreen,
                currentSpaceID: currentID
            )
        }
        return nil
    }

    private static func spaceID(_ dict: [String: Any]) -> Int? {
        (dict["ManagedSpaceID"] as? Int) ?? (dict["id64"] as? Int)
    }
}

/// 「这扇窗现在属于哪些空间」。issue #19 的修复靠它读回验收——只赋一遍
/// `collectionBehavior` 不保证成功，不读回就不知道修没修好。
///
/// selector `0x7` = 取全部空间（与 Dock / WindowServer 内部用法一致）。开销与
/// `SLSCopyManagedDisplaySpaces` 同量级（`Docs/05` 实测 0.132ms/次），只在面板显隐
/// 与空间切换时调，不在事件路径上。
enum WindowSpaceMembershipReader {
    private typealias MainConnectionIDFn = @convention(c) () -> Int32
    private typealias CopySpacesForWindowsFn = @convention(c) (Int32, Int32, CFArray) -> CFArray?

    private static let symbols: (cid: Int32, copy: CopySpacesForWindowsFn)? = {
        guard let handle = dlopen(
            "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight",
            RTLD_LAZY
        ),
            let cidSym = dlsym(handle, "SLSMainConnectionID"),
            let copySym = dlsym(handle, "SLSCopySpacesForWindows")
        else { return nil }
        let cid = unsafeBitCast(cidSym, to: MainConnectionIDFn.self)()
        return (cid, unsafeBitCast(copySym, to: CopySpacesForWindowsFn.self))
    }()

    /// 读不到（符号缺失 / 窗口号无效）返回 nil —— 调用方必须把它当作「不知道」，
    /// 而不是「什么空间都不属于」，否则一次读失败会触发一轮无谓的修复。
    static func spaceIDs(forWindowNumber windowNumber: Int) -> [Int]? {
        guard windowNumber > 0, let symbols else { return nil }
        guard let raw = symbols.copy(
            symbols.cid,
            0x7,
            [NSNumber(value: windowNumber)] as CFArray
        ) as? [NSNumber] else { return nil }
        return raw.map(\.intValue)
    }
}
