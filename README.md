# 音频设备优先级管理工具

这是一个 macOS 命令行工具，用于锁定系统的音频输入和输出设备，防止因为新设备插入而导致的自动切换。

## 功能特性

- ✅ 同时管理输入设备（麦克风）和输出设备（扬声器/耳机）
- ✅ 支持优先级系统 - 可以为多个设备设置优先级顺序
- ✅ 实时监听设备变化，自动切换到最高优先级设备
- ✅ 配置持久化保存在 `~/.audio-device-priority.json`
- ✅ 交互式配置向导，简单易用

## 安装

### 编译

```bash
swift build -c release
```

编译完成后，可执行文件位于：`.build/release/default-input-sound`

### 安装到系统

```bash
# 复制到系统路径
sudo cp .build/release/default-input-sound /usr/local/bin/

# 或者创建符号链接
sudo ln -s $(pwd)/.build/release/default-input-sound /usr/local/bin/default-input-sound
```

## 使用方法

### 1. 运行程序

```bash
./build/release/default-input-sound
```

或者如果已安装到系统：

```bash
default-input-sound
```

### 2. 主菜单

程序启动后会显示交互式菜单：

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🎵 音频设备优先级管理工具
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

1. 列出所有音频设备
2. 配置设备优先级
3. 查看当前配置
4. 开始监听 (锁定设备)
5. 退出

请选择操作 (1-5):
```

### 3. 配置设备优先级

选择 `2` 进入配置向导：

1. 首先会列出所有可用的输入设备
2. 按照优先级顺序输入设备编号（用空格分隔）
   - 例如：`2 1 3` 表示第2个设备优先级最高，其次是第1个，最后是第3个
3. 然后配置输出设备，步骤相同
4. 配置会自动保存到 `~/.audio-device-priority.json`

### 4. 开始监听

选择 `4` 开始监听设备变化：

- 程序会立即将设备切换到配置的最高优先级设备
- 当检测到设备变化时（如插入新设备），自动切换回最高优先级设备
- 按 `Ctrl+C` 退出监听

## 配置文件示例

配置文件保存在 `~/.audio-device-priority.json`：

```json
{
  "inputDevices": [
    {
      "deviceName": "BOYA K5 RX",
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

## 工作原理

1. **设备监听**: 使用 CoreAudio 框架监听系统音频设备的变化
2. **优先级匹配**: 当检测到变化时，从配置的优先级列表中查找当前可用的最高优先级设备
3. **自动切换**: 如果当前默认设备不是最高优先级，自动切换到最高优先级设备

## 使用场景

### 场景 1: 固定使用某个麦克风

你有一个专业麦克风（如 BOYA K5），希望它在连接时始终作为默认输入设备，即使插入其他麦克风也不改变。

### 场景 2: 设备优先级顺序

你有多个音频设备，希望按照特定的优先级自动选择：
1. AirPods Pro（最高优先级）
2. 外接音箱
3. MacBook 内置扬声器（备选）

## 技术细节

- **语言**: Swift 6.1
- **框架**: CoreAudio
- **平台**: macOS
- **并发**: 使用 CoreAudio 的监听机制，无需轮询

## 注意事项

- 该工具需要运行时才能锁定设备，退出后锁定失效
- 首次运行可能需要授予音频设备访问权限
- 配置文件中的设备名称使用包含匹配，只需包含设备名称的部分文字即可

## 与参考项目的区别

参考项目 [set-boya-k5-as-default-input-sound](https://github.com/wshuyi/set-boya-k5-as-default-input-sound)：
- ✓ 只支持输入设备
- ✓ 只能锁定单个设备
- ✓ 使用 shell 脚本 + LaunchAgent
- ✓ 需要安装 Homebrew 工具

本项目：
- ✅ 同时支持输入和输出设备
- ✅ 支持多设备优先级系统
- ✅ 纯 Swift 实现，无需额外依赖
- ✅ 交互式配置界面
- ✅ 手动启动即可（也可配置为 LaunchAgent 自动启动）

## 故障排除

### 设备名称不匹配

如果配置的设备名称无法匹配，请：
1. 选择菜单 `1` 列出所有设备
2. 复制准确的设备名称
3. 重新配置优先级

### 权限问题

如果遇到权限问题，请检查：
- 系统偏好设置 → 安全性与隐私 → 麦克风/音频
- 确保终端或应用程序有访问权限

## License

MIT
