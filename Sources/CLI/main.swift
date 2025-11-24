// AIDEV-NOTE: 主程序入口，提供简单的交互式菜单
import Foundation
import AudioCore

// 信号处理，用于 Ctrl+C 退出
signal(SIGINT) { _ in
    print("\n\n收到退出信号，正在停止...")
    AudioDeviceMonitor.shared.stopMonitoring()
    exit(0)
}

/// 打印主菜单
func printMainMenu() {
    print("\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    print("🎵 音频设备优先级管理工具")
    print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n")
    print("1. 列出所有音频设备")
    print("2. 配置设备优先级")
    print("3. 查看当前配置")
    print("4. 开始监听 (锁定设备)")
    print("5. 退出")
    print("\n请选择操作 (1-5): ", terminator: "")
}

/// 列出所有音频设备
func listAllDevices() {
    do {
        print("\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        print("📋 所有音频设备列表")
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n")

        // 列出输入设备
        print("🎤 输入设备 (麦克风):")
        let inputDevices = try AudioDeviceManager.getAllDevices(type: .input)
        if inputDevices.isEmpty {
            print("  (无可用设备)")
        } else {
            for (index, device) in inputDevices.enumerated() {
                let marker = isCurrentDefaultInput(device: device) ? " ⭐ (当前默认)" : ""
                print("  \(index + 1). \(device.name)\(marker)")
            }
        }

        // 列出输出设备
        print("\n🔊 输出设备 (扬声器/耳机):")
        let outputDevices = try AudioDeviceManager.getAllDevices(type: .output)
        if outputDevices.isEmpty {
            print("  (无可用设备)")
        } else {
            for (index, device) in outputDevices.enumerated() {
                let marker = isCurrentDefaultOutput(device: device) ? " ⭐ (当前默认)" : ""
                print("  \(index + 1). \(device.name)\(marker)")
            }
        }

        print("\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n")
    } catch {
        print("❌ 获取设备列表失败: \(error)")
    }
}

/// 检查是否为当前默认输入设备
func isCurrentDefaultInput(device: AudioDevice) -> Bool {
    if let current = try? AudioDeviceManager.getDefaultInputDevice() {
        return current.id == device.id
    }
    return false
}

/// 检查是否为当前默认输出设备
func isCurrentDefaultOutput(device: AudioDevice) -> Bool {
    if let current = try? AudioDeviceManager.getDefaultOutputDevice() {
        return current.id == device.id
    }
    return false
}

/// 主程序循环
func main() {
    var shouldExit = false

    while !shouldExit {
        printMainMenu()

        guard let input = readLine()?.trimmingCharacters(in: .whitespaces) else {
            continue
        }

        switch input {
        case "1":
            listAllDevices()

        case "2":
            do {
                try ConfigManager.shared.interactiveConfig()
            } catch {
                print("❌ 配置失败: \(error)")
            }

        case "3":
            ConfigManager.shared.printConfig()

        case "4":
            print("\n🚀 准备启动设备监听...")
            let config = ConfigManager.shared.getConfig()

            if config.inputDevices.isEmpty && config.outputDevices.isEmpty {
                print("⚠️ 警告: 你还没有配置任何设备优先级")
                print("是否继续? (y/n): ", terminator: "")

                if let answer = readLine()?.lowercased(), answer == "y" {
                    AudioDeviceMonitor.shared.startMonitoring()
                    shouldExit = true
                } else {
                    print("已取消")
                }
            } else {
                ConfigManager.shared.printConfig()
                print("即将开始监听并锁定设备...")
                AudioDeviceMonitor.shared.startMonitoring()
                shouldExit = true
            }

        case "5":
            print("\n👋 再见！")
            shouldExit = true

        default:
            print("\n❌ 无效的选择，请输入 1-5")
        }
    }
}

// 启动程序
main()
