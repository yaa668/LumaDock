macOS 原生多窗口任务栏，支持 Intel 和 Apple Silicon，最低系统版本为 macOS 12。

## 安装

在下方 Assets 下载 **LumaDock-1.0.0.dmg**，打开镜像，将「流光 Dock」拖入「应用程序」。首次运行时，在「隐私与安全性 → 辅助功能」中授权以管理窗口。

## 功能与验证

- 支持多窗口独立显示、拖拽排序、多显示器、应用抽屉和自动隐藏。
- 移除在线更新、订阅、反馈上传和全局输入监听。窗口管理保留本地状态通知。
- 沿用已发布到下载目录的同一份 1.0.0 镜像。构建时已挂载检查，并验证双架构、版本和临时签名。附件包含 SHA-256 校验文件。
- **未使用 Developer ID 签名，未经 Apple 公证，macOS 可能阻止启动。** 尚未完成真机和网络流量验收。[测试记录](https://github.com/yaa668/LumaDock/actions/runs/51095303336) · [镜像构建源码](https://github.com/yaa668/LumaDock/tree/1532e0094125ce4c8c694c50db186b5b35a4a9fa)

基于 Tungsten Edge 独立开发，遵循 GPL-3.0-or-later。
