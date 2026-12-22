#!/bin/bash
set -eu
cd "$(dirname "$0")"
if ! xcodebuild -version 2>/dev/null | grep -Eq '^Xcode (2[6-9]|[3-9][0-9])\.'; then
  printf '%s\n' '请先安装并打开 Xcode 26 或更新版本，在 Xcode 设置中选好命令行工具。'
  exit 1
fi
printf '%s\n' '正在检查流光 Dock 源码和图标…'
python3 Scripts/check_offline.py
printf '%s\n' '正在构建 Intel 和 Apple Silicon 版本，详细日志保存在 build/release.log。'
if bash Scripts/build.sh; then
  printf '%s\n' '打包完成。此测试版使用临时签名，尚未经过 Apple 公证。'
  open -R "$PWD/dist/流光 Dock-V1.0.0.dmg"
else
  printf '%s\n' '构建失败，请查看上方错误和 build/release.log。'
  exit 1
fi
