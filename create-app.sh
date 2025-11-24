#!/bin/bash

# 音频设备优先级管理工具 - 创建 .app 包

APP_NAME="AudioDevicePriority"
BUILD_DIR=".build/release"
APP_DIR="${APP_NAME}.app"

echo "🔨 创建 macOS 应用程序包..."

# 清理旧的 .app 目录
if [ -d "$APP_DIR" ]; then
    rm -rf "$APP_DIR"
fi

# 创建 .app 包结构
mkdir -p "${APP_DIR}/Contents/MacOS"
mkdir -p "${APP_DIR}/Contents/Resources"

# 复制可执行文件
echo "📦 复制可执行文件..."
cp "${BUILD_DIR}/${APP_NAME}" "${APP_DIR}/Contents/MacOS/"

# 创建 Info.plist
echo "📝 创建 Info.plist..."
cat > "${APP_DIR}/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleExecutable</key>
    <string>AudioDevicePriority</string>
    <key>CFBundleIdentifier</key>
    <string>com.douba.audio-device-priority</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>音频设备优先级</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2025</string>
    <key>NSMicrophoneUsageDescription</key>
    <string>需要访问麦克风以管理音频输入设备</string>
</dict>
</plist>
EOF

echo "✅ 应用程序包创建完成: ${APP_DIR}"
echo ""
echo "📱 安装到应用程序文件夹:"
echo "   cp -r ${APP_DIR} /Applications/"
echo ""
echo "🚀 或直接从当前目录启动:"
echo "   open ${APP_DIR}"
