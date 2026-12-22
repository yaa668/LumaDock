# 流光 Dock · 开发记录

2026-12-22 · 基于 moonbai-studio/tungsten-edge 0.19.1，固定提交 6528217f49307828e6d5e09ce7e3ef3a223839c9。独立发行，GPL-3.0-or-later。目标版本 1.0.0。

- [x] 核对仓库、原始版本和已确认图标
- [x] 导入原生工程，替换品牌和资源
- [x] 删除更新、订阅、反馈、全局输入监听，保留本地窗口通知
- [x] 源码静态检查和工程引用校验
- [ ] Xcode 编译、DMG 验证、测试套件
- [ ] 真机测试、签名和公证

断点续作请先阅读本文件并检查 git log、git status 和 Actions 最近一次运行。未经过验证的构建不得标为正式版。

已完成首轮静态扫描。下一步核对 macOS 构建日志、单元测试结果。重点实测同应用多窗口切换、跨屏拖动、抽屉和弹层收起、全屏切换、自动隐藏、SVG 导入、断网冷启动、进程 DNS 与套接字、退出恢复系统 Dock。

### 检查点 cc63d71

- 首版共 408 个仓库文件。已核对远端目录树和本地暂存树一致。
- `python3 Scripts/check_offline.py` 检查 238 个源文件，通过。构建脚本通过 Bash 语法检查。
- 当前环境是 Linux，无法在本机运行 Xcode。先检查 GitHub Actions 中「流光 Dock macOS」工作流。未取得成功日志前不要将安装包标记为已验证。

### 第二轮

清除了原版订阅、滚轮反转、快捷键、预测全屏的残留偏好设置，禁用运行期问题日志和窗口异常日志的默认写入。macOS 26 队列等待期间增加 macOS 15 + Xcode 26 验证，保留编译和测试日志。断开后先按提交 SHA 查询 push 事件，再查作业结果与测试包。

### 第三轮

已核对 358 份 Swift 文件引用、Xcode 对象引用、Scheme 和图标尺寸。增加「构建流光Dock.command」供 Mac 本地双击构建。下载 ZIP 后解压到独立目录，不能在压缩包内直接运行。当前安装包仅计划使用临时签名。

恢复时以 main 最新 SHA 为准。检查 [Actions](https://github.com/yaa668/LumaDock/actions/workflows/macos.yml) 对应运行的 build 作业。有失败先查看 build-logs 中的 release.log 和 test.log，处理第一条编译报错后重跑。成功后校验 LumaDock-1.0.0-test 中的 DMG，确认两个架构、权限与实际网络行为。

### DMG 发布

通过 macOS Intel 构建机交叉编译双架构包。打包后重新挂载镜像，检查版本、签名、架构和应用程序快捷方式。通过测试后向 Releases 发布 v1.0.0-test.1 及 SHA256SUMS.txt。恢复时以最新带发布标记的提交为准。

### 已生成 1.0.0 预览安装包

构建 51090513613 的 Release 产物来自 1532e0094125ce4c8c694c50db186b5b35a4a9fa。已在 Mac 重新挂载并检查临时签名、应用标识、版本、Intel 和 Apple Silicon 架构。独立下载校验 SHA-256 为 7ab647d8c72662a87f3def892b02c0d85bdf555f56faf98912d36f76f02f6563。原测试工程的模块名导致测试未启动，现已将 40 个测试文件改为引用 LumaDock，单独重跑。发布此已验证镜像时明确标注预览状态。

GitHub Releases 返回 403，改用 downloads 目录存储测试镜像。对应源码固定为 1532e00。

### v1.0.0 正式发布

按用户指示在 GitHub Releases 发布已验签的同一份镜像，不更换二进制。发布工作流检查 Latest 标签并回下载比对。临时签名及未公证状态见 RELEASE.md。
