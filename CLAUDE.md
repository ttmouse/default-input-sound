# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目概述

这是一个 macOS 音频设备优先级管理工具,用于锁定系统的音频输入和输出设备,防止因新设备插入而导致的自动切换。项目使用 Swift 6.1 开发,基于 CoreAudio 框架实现实时设备监听和自动切换。

## 项目结构

项目包含两个独立的可执行文件和一个共享的核心模块:

```
Sources/
├── Core/              # AudioCore - 共享核心模块
│   ├── AudioDeviceManager.swift     # CoreAudio 设备管理
│   ├── ConfigManager.swift          # 优先级配置管理
│   └── AudioDeviceMonitor.swift     # 设备变化监听器
├── App/               # GUI 菜单栏应用
│   ├── AudioDevicePriorityApp.swift # SwiftUI App 入口
│   ├── MenuBarManager.swift         # 菜单栏管理
│   ├── MainView.swift               # 主界面视图
│   └── DraggableDeviceList.swift    # 可拖拽设备列表
└── CLI/               # 命令行工具
    └── main.swift                   # 交互式 CLI 入口
```

### 核心模块 (AudioCore)

所有音频相关的核心功能都在 `Sources/Core/` 中实现,由 CLI 和 GUI 两个可执行文件共享:

- **AudioDeviceManager**: CoreAudio 底层操作封装
  - 获取所有音频设备列表
  - 获取/设置默认输入/输出设备
  - 检查设备是否有输入/输出通道

- **ConfigManager**: 设备优先级配置管理
  - 配置文件位置: `~/.audio-device-priority.json`
  - 支持输入/输出设备的优先级排序
  - 提供交互式配置向导 (CLI 使用)

- **AudioDeviceMonitor**: 实时设备变化监听
  - 监听设备列表变化
  - 监听默认输入/输出设备变化
  - 自动切换到最高优先级设备
  - 使用 CoreAudio 回调机制实现异步监听

## 构建和开发命令

### 编译项目

```bash
# 编译 debug 版本
swift build

# 编译 release 版本
swift build -c release

# 仅编译 GUI 版本
swift build --product AudioDevicePriority

# 仅编译 CLI 版本
swift build --product default-input-sound
```

### 运行可执行文件

```bash
# 运行 CLI 版本
.build/release/default-input-sound

# 运行 GUI 版本
.build/release/AudioDevicePriority
```

### 创建 macOS 应用包

```bash
# 需要先编译 release 版本
swift build -c release

# 运行脚本创建 .app 包
./create-app.sh

# 启动应用
open AudioDevicePriority.app
```

## 关键技术细节

### CoreAudio 监听机制

项目使用 CoreAudio 的 Property Listener 机制实现设备变化监听,监听三种事件:
1. 设备列表变化 (kAudioHardwarePropertyDevices)
2. 默认输入设备变化 (kAudioHardwarePropertyDefaultInputDevice)
3. 默认输出设备变化 (kAudioHardwarePropertyDefaultOutputDevice)

监听器通过 C 回调函数实现,回调中使用 `Unmanaged` 获取 Swift 对象引用。

### 优先级匹配逻辑

配置文件中的设备名称使用**包含匹配**而非精确匹配:
- 配置: `"BOYA K5"`
- 可以匹配: `"BOYA K5 RX"`, `"BOYA K5 TX"` 等

这使得配置更加灵活,但需要注意名称不要过于简短导致误匹配。

### 并发安全

- `ConfigManager.shared` 和 `AudioDeviceMonitor.shared` 使用 `nonisolated(unsafe)` 标记
- CoreAudio 回调在系统线程执行,需要确保线程安全
- GUI 更新使用 `@Published` 和 `NotificationCenter` 实现响应式更新

### AIDEV 锚点注释

代码中使用 `AIDEV-NOTE:` 标记重要的架构决策和实现细节:
- 在修改代码前,先 grep 相关的 AIDEV 注释
- 添加新的复杂逻辑时,应该添加相应的 AIDEV 注释
- **不要删除现有的 AIDEV 注释**,除非有明确的人工指令

## 平台要求

- macOS 14.0 (Sonoma) 或更高版本
- Swift 6.1
- 无需外部依赖库

## 配置文件格式

```json
{
  "inputDevices": [
    {
      "deviceName": "BOYA K5 RX",
      "priority": 1
    }
  ],
  "outputDevices": [
    {
      "deviceName": "AirPods Pro",
      "priority": 1
    }
  ]
}
```

- `priority` 数值越小优先级越高
- 设备名称支持部分匹配
- 配置自动按优先级排序

## 开发注意事项

### 修改 CoreAudio 代码时

1. CoreAudio API 返回 OSStatus,必须检查 `noErr`
2. 注意内存管理,使用 `Unmanaged` 时要配对 `passUnretained` 和 `fromOpaque`
3. 回调函数必须是顶层函数或静态方法,不能是闭包
4. 音频设备 ID 可能在系统重启后改变,应该使用 UID 作为持久化标识

### 修改配置管理时

1. 保持配置文件向后兼容
2. 更新配置后立即保存到文件
3. 配置加载失败时应该提供友好的错误信息

### 修改 GUI 代码时

1. 所有 CoreAudio 操作应该在后台线程执行
2. UI 更新必须在主线程进行
3. 使用 NotificationCenter 在 Core 模块和 App 模块间通信

### 权限说明

应用需要音频设备访问权限,已在 `Info.plist` 中声明:
- `NSMicrophoneUsageDescription`: 需要访问麦克风以管理音频输入设备

## 常见问题

### 设备未自动切换

检查以下几点:
1. 监听是否已启动 (`AudioDeviceMonitor.shared.startMonitoring()`)
2. 配置文件中的设备名称是否能匹配到实际设备
3. 优先级设置是否正确 (数字越小优先级越高)

### 编译错误

如果遇到 Swift 6 并发相关的错误,检查:
- 确保使用 Swift 6.1 或更高版本
- `nonisolated(unsafe)` 标记是否正确使用
- 回调函数是否正确声明为顶层函数
