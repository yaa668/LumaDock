# 流光 Dock

## [直接下载「流光 Dock」1.0.1 正式版 DMG](https://github.com/yaa668/LumaDock/releases/download/v1.0.1/LumaDock-1.0.1.dmg)

[正式版发布页](https://github.com/yaa668/LumaDock/releases/tag/v1.0.1) · [校验文件](https://github.com/yaa668/LumaDock/releases/download/v1.0.1/SHA256SUMS.txt) · [对应源码](https://github.com/yaa668/LumaDock/tree/v1.0.1) · [构建与测试](https://github.com/yaa668/LumaDock/actions/runs/52505279234) · [历史版本](downloads/)

支持 Intel 和 Apple Silicon。此版本仅临时签名，未经过 Apple 公证或真机验收。

![流光 Dock](Resources/Assets.xcassets/AppIcon.appiconset/icon-128.png)

macOS 原生多窗口任务栏，源码版本 1.0.1。以窗口显示标题，支持拖拽排序、多屏、最小化、抽屉及自动隐藏。源自 [Tungsten Edge 0.19.1](https://github.com/moonbai-studio/tungsten-edge/tree/6528217f49307828e6d5e09ce7e3ef3a223839c9)，由本项目独立修改。原作版权归 Moonbai Studio 等原贡献者所有。修改日期 2026-12-29。遵循 [GPL-3.0-or-later](LICENSE) 和原作[商标政策](TRADEMARK.md)，未经原作者背书。

## 运行和权限

需 macOS 12 或更新版本。将应用复制到「应用程序」后启动。在「系统设置 → 隐私与安全性 → 辅助功能」授权以读取和管理窗口。部分访达和废纸篓操作可能请求自动化权限。退出前可在菜单选择恢复系统 Dock。更换本地签名的构建后可能需要重新授权。

## 窗口详情和缩略图（1.0.1）

- 任务栏设置中选择自动宽度或固定宽度，单个实际窗口也显示标题。自动模式原生高度下整卡最多 180 pt。固定启动项无窗口时保持图标，原生标签页仍归入同一窗口。最小化窗口标题变淡。
- macOS 14 起可单独打开「悬停显示窗口缩略图」，默认关闭。首次开启按系统提示允许屏幕录制，必要时退出并重新打开流光 Dock。拒绝授权不影响窗口标题。macOS 12、13 仅支持文字提示。
- 在普通窗口卡上停留约 300 毫秒获取单张预览，移到预览上点击切换窗口。切换卡片或离开后释放图片，不写入磁盘。最小化、隐藏或无法获取图像时仅显示文字。受系统保护的内容可能为空白。

## 离线版差异

- 移除更新、反馈、订阅、商业服务、全局快捷键、滚轮反转、全屏输入预测及全局鼠标事件监听。依靠窗口通知和本地界面事件，自动隐藏及跨屏定位按需查询指针位置。全屏过渡可能短暂闪烁，切换应用时收起弹层。
- 文件夹按需加载，废纸篓在激活或操作时刷新。菜单按需读取系统最近文档，不另建文件使用频率账本。目录枚举拒绝检测到的远程卷、iCloud 项目和常见云盘目录。
- 本地偏好、固定项目、文件中转站和诊断等可能含敏感信息。系统 Finder、文件提供商、系统签名检查及用户启动的其他应用有各自网络行为。源码扫描不证明运行时零流量。
- 独立图标、应用标识和配置。手动更新。请勿同时运行原版与此分支来管理系统 Dock。

## 构建

也可以在安装了 Xcode 26 的 Mac 上双击「构建流光Dock.command」。请先审阅代码，执行成功后 Finder 会显示 DMG。

完整源码及构建脚本随仓库提供。使用安装 Xcode 26 的 Mac，在仓库根目录执行以下命令。

```sh
python3 Scripts/check_offline.py
bash Scripts/build.sh
```

输出目标为 `dist/流光 Dock-V1.0.1.dmg`，包含 Intel 和 Apple Silicon 架构。脚本使用临时签名，未使用 Developer ID 且未公证，macOS 可能阻止直接打开。建议从审阅过的源码本机构建。测试进度见 [PROGRESS.md](PROGRESS.md)。
