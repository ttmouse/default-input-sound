# 音频设备优先级管理工具 - GUI 版本

这是一个 macOS 菜单栏应用，用于锁定系统的音频输入和输出设备，防止因为新设备插入而导致的自动切换。

## 功能特性

- 🎨 **现代化 SwiftUI 界面** - 美观易用的图形界面
- 📍 **菜单栏常驻** - 图标常驻系统菜单栏，随时访问
- 🖱️ **拖拽排序** - 直观的拖拽操作设置设备优先级
- 🔄 **实时刷新** - 一键刷新音频设备列表
- ⚡ **自动保存** - 优先级配置自动持久化
- 🎯 **状态指示** - 实时显示监听状态

## 两个版本

项目包含两个独立的可执行文件：

1. **AudioDevicePriority** (GUI 版本) - 菜单栏应用
2. **default-input-sound** (CLI 版本) - 命令行工具

## 安装

### 编译

```bash
# 编译 release 版本
swift build -c release

# 会生成两个可执行文件：
# - .build/release/AudioDevicePriority  (GUI版本)
# - .build/release/default-input-sound  (CLI版本)
```

### 运行 GUI 应用

```bash
# 直接运行
.build/release/AudioDevicePriority
```

应用会在菜单栏显示一个扬声器图标 🔊。

### 安装到应用程序文件夹（可选）

```bash
# 复制到应用程序目录
cp .build/release/AudioDevicePriority /Applications/
```

## 使用方法

### 1. 启动应用

运行后，菜单栏会出现一个扬声器图标。

### 2. 打开主面板

点击菜单栏图标，弹出主界面：

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🎵 音频设备优先级           [刷新]
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🎤 输入设备 (麦克风)
┌────────────────────────────────┐
│ ≡  1  Wireless GO II RX   ⭐   │
│ ≡  2  MacBook Pro 麦克风        │
│ ≡  3  AirPods Pro         ➕   │
└────────────────────────────────┘

🔊 输出设备 (扬声器/耳机)
┌────────────────────────────────┐
│ ≡  1  AirPods Pro         ⭐   │
│ ≡  2  MacBook Pro 扬声器        │
│ ≡  3  外置音箱            ➕   │
└────────────────────────────────┘

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🟢 监听中    [保存配置]  [停止监听]
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

### 3. 设置优先级

#### 方法 1: 拖拽排序（推荐）

1. 将鼠标悬停在设备行上
2. 按住拖拽把手 `≡` 不放
3. 拖动到目标位置
4. 松开鼠标完成排序

#### 方法 2: 添加/移除优先级

- 点击 `➕` 将设备添加到优先级列表
- 点击 `❌` 从优先级列表移除设备

### 4. 刷新设备

点击右上角的 🔄 刷新按钮，重新扫描所有音频设备。

### 5. 保存配置

调整优先级后，点击 **保存配置** 按钮：
- 配置自动保存到 `~/.audio-device-priority.json`
- 下次启动自动加载

### 6. 开始/停止监听

- **开始监听**: 点击绿色按钮启动设备监听
  - 立即切换到最高优先级设备
  - 实时监控设备变化
  - 自动切换回优先级设备

- **停止监听**: 点击红色按钮停止
  - 不再自动切换设备
  - 保持最后状态

### 7. 退出应用

- **方式 1**: Command+Q 退出应用
- **方式 2**: 右键菜单栏图标 → 退出（如果实现了右键菜单）

## 界面说明

### 设备列表项

```
≡  1  Wireless GO II RX   ⭐
│  │  │                   │
│  │  │                   └─ 当前默认设备标记
│  │  └───────────────────── 设备名称
│  └──────────────────────── 优先级编号
└─────────────────────────── 拖拽把手
```

### 底部控制栏

- **🟢/⚫ 监听状态**: 显示当前是否在监听设备变化
- **保存配置按钮**: 保存当前的优先级设置
- **开始/停止监听按钮**: 控制设备监听

## 工作原理

1. **优先级系统**:
   - 数字越小优先级越高
   - 1号设备优先级最高

2. **自动切换逻辑**:
   - 检测到设备变化时
   - 查找当前可用的最高优先级设备
   - 如果当前默认设备不是最高优先级
   - 自动切换到最高优先级设备

3. **实时监听**:
   - 使用 CoreAudio 框架
   - 监听三种事件：
     - 设备列表变化
     - 默认输入设备变化
     - 默认输出设备变化

## 使用场景

### 场景 1: 专业录音场景

你有一个专业麦克风（如 Wireless GO II），希望它始终作为默认输入设备：

1. 将专业麦克风拖到输入设备列表第1位
2. 保存配置
3. 开始监听
4. 即使插入其他麦克风，系统也会自动切回专业麦克风

### 场景 2: 多设备办公

你有多个音频设备，希望按优先级自动选择：

1. 设置优先级：
   - AirPods Pro（最高）
   - 外置音箱
   - MacBook 内置扬声器（备选）

2. AirPods 连接时 → 自动切换到 AirPods
3. AirPods 断开时 → 自动切换到外置音箱
4. 外置音箱关闭时 → 自动切换到内置扬声器

## 配置文件

配置文件保存在：`~/.audio-device-priority.json`

```json
{
  "inputDevices": [
    {
      "deviceName": "Wireless GO II RX",
      "priority": 1
    },
    {
      "deviceName": "MacBook Pro Microphone",
      "priority": 2
    }
  ],
  "outputDevices": [
    {
      "deviceName": "AirPods Pro",
      "priority": 1
    },
    {
      "deviceName": "MacBook Pro Speakers",
      "priority": 2
    }
  ]
}
```

## 技术细节

- **语言**: Swift 6.1
- **框架**: SwiftUI + AppKit + CoreAudio
- **平台**: macOS 14.0+
- **架构**: 模块化设计
  - `AudioCore`: 核心音频设备管理
  - `App`: SwiftUI GUI 界面
  - `CLI`: 命令行工具

## 与命令行版本的区别

| 特性 | GUI 版本 | CLI 版本 |
|------|----------|----------|
| 界面 | 图形界面 | 命令行 |
| 设置优先级 | 拖拽排序 | 交互式输入 |
| 刷新设备 | 一键刷新 | 需重启 |
| 常驻运行 | 菜单栏图标 | 终端窗口 |
| 状态显示 | 实时可视化 | 文本输出 |

## 系统要求

- macOS 14.0 (Sonoma) 或更高版本
- Apple Silicon 或 Intel 处理器
- 无需额外依赖

## 故障排除

### 菜单栏图标不显示

确保应用有权限访问系统菜单栏：
```bash
# 检查应用是否正常启动
ps aux | grep AudioDevicePriority
```

### 设备未自动切换

1. 检查监听状态是否为 "监听中"
2. 验证设备优先级配置是否正确
3. 查看终端输出的日志信息

### 权限问题

首次运行可能需要授予权限：
- 系统偏好设置 → 安全性与隐私 → 麦克风
- 确保应用有访问权限

## 开发相关

### 项目结构

```
Sources/
├── Core/              # 核心模块
│   ├── AudioDeviceManager.swift
│   ├── ConfigManager.swift
│   └── AudioDeviceMonitor.swift
├── App/               # GUI 应用
│   ├── AudioDevicePriorityApp.swift
│   ├── MenuBarManager.swift
│   ├── MainView.swift
│   └── DraggableDeviceList.swift
└── CLI/               # 命令行工具
    └── main.swift
```

### 编译选项

```bash
# Debug 版本
swift build

# Release 版本
swift build -c release

# 仅编译 GUI 版本
swift build --product AudioDevicePriority

# 仅编译 CLI 版本
swift build --product default-input-sound
```

## License

MIT

## 贡献

欢迎提交 Issue 和 Pull Request！
