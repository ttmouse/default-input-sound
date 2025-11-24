// AIDEV-NOTE: 设备优先级配置管理，支持输入/输出设备优先级设置
import Foundation

/// 设备优先级配置项
public struct DevicePriority: Codable {
    public let deviceName: String
    public let priority: Int  // 数值越小优先级越高

    public init(deviceName: String, priority: Int) {
        self.deviceName = deviceName
        self.priority = priority
    }
}

/// 完整的音频设备优先级配置
public struct AudioDeviceConfig: Codable {
    public var inputDevices: [DevicePriority]
    public var outputDevices: [DevicePriority]

    public init(inputDevices: [DevicePriority] = [], outputDevices: [DevicePriority] = []) {
        self.inputDevices = inputDevices.sorted { $0.priority < $1.priority }
        self.outputDevices = outputDevices.sorted { $0.priority < $1.priority }
    }

    /// 添加或更新输入设备优先级
    mutating public func setInputDevicePriority(deviceName: String, priority: Int) {
        inputDevices.removeAll { $0.deviceName == deviceName }
        inputDevices.append(DevicePriority(deviceName: deviceName, priority: priority))
        inputDevices.sort { $0.priority < $1.priority }
    }

    /// 添加或更新输出设备优先级
    mutating public func setOutputDevicePriority(deviceName: String, priority: Int) {
        outputDevices.removeAll { $0.deviceName == deviceName }
        outputDevices.append(DevicePriority(deviceName: deviceName, priority: priority))
        outputDevices.sort { $0.priority < $1.priority }
    }

    /// 移除输入设备
    mutating public func removeInputDevice(deviceName: String) {
        inputDevices.removeAll { $0.deviceName == deviceName }
    }

    /// 移除输出设备
    mutating public func removeOutputDevice(deviceName: String) {
        outputDevices.removeAll { $0.deviceName == deviceName }
    }

    /// 获取最高优先级的可用输入设备
    public func getPreferredInputDevice(availableDevices: [AudioDevice]) -> AudioDevice? {
        for priority in inputDevices {
            if let device = availableDevices.first(where: { $0.name.contains(priority.deviceName) }) {
                return device
            }
        }
        return nil
    }

    /// 获取最高优先级的可用输出设备
    public func getPreferredOutputDevice(availableDevices: [AudioDevice]) -> AudioDevice? {
        for priority in outputDevices {
            if let device = availableDevices.first(where: { $0.name.contains(priority.deviceName) }) {
                return device
            }
        }
        return nil
    }
}

/// 配置文件管理器
public class ConfigManager {
    public nonisolated(unsafe) static let shared = ConfigManager()

    private let configURL: URL
    private var config: AudioDeviceConfig

    private init() {
        // 配置文件保存在用户目录下
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        self.configURL = homeDir.appendingPathComponent(".audio-device-priority.json")

        // 尝试加载配置，如果不存在则创建默认配置
        if let loadedConfig = ConfigManager.loadConfig(from: configURL) {
            self.config = loadedConfig
        } else {
            self.config = AudioDeviceConfig()
        }
    }

    /// 获取当前配置
    public func getConfig() -> AudioDeviceConfig {
        return config
    }

    /// 更新配置
    public func updateConfig(_ newConfig: AudioDeviceConfig) throws {
        self.config = newConfig
        try saveConfig()
    }

    /// 保存配置到文件
    private func saveConfig() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let data = try encoder.encode(config)
        try data.write(to: configURL)

        print("✅ 配置已保存到: \(configURL.path)")
    }

    /// 从文件加载配置
    private static func loadConfig(from url: URL) -> AudioDeviceConfig? {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }

        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            return try decoder.decode(AudioDeviceConfig.self, from: data)
        } catch {
            print("⚠️ 加载配置失败: \(error)")
            return nil
        }
    }

    /// 显示当前配置
    public func printConfig() {
        print("\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        print("📋 当前音频设备优先级配置")
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n")

        print("🎤 输入设备 (麦克风):")
        if config.inputDevices.isEmpty {
            print("  (未配置)")
        } else {
            for device in config.inputDevices {
                print("  \(device.priority). \(device.deviceName)")
            }
        }

        print("\n🔊 输出设备 (扬声器/耳机):")
        if config.outputDevices.isEmpty {
            print("  (未配置)")
        } else {
            for device in config.outputDevices {
                print("  \(device.priority). \(device.deviceName)")
            }
        }

        print("\n配置文件位置: \(configURL.path)")
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n")
    }

    /// 交互式配置向导
    public func interactiveConfig() throws {
        print("\n🔧 音频设备优先级配置向导")
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n")

        // 获取所有可用设备
        let inputDevices = try AudioDeviceManager.getAllDevices(type: .input)
        let outputDevices = try AudioDeviceManager.getAllDevices(type: .output)

        // 配置输入设备
        print("📝 配置输入设备 (麦克风) 优先级\n")
        print("可用的输入设备:")
        for (index, device) in inputDevices.enumerated() {
            print("  \(index + 1). \(device.name)")
        }

        print("\n请按优先级顺序输入设备编号，用空格分隔 (例如: 2 1 3):")
        print("留空则跳过输入设备配置")
        if let input = readLine()?.trimmingCharacters(in: .whitespaces), !input.isEmpty {
            let indices = input.split(separator: " ").compactMap { Int($0) }
            var newConfig = config
            newConfig.inputDevices.removeAll()

            for (priority, index) in indices.enumerated() {
                if index > 0 && index <= inputDevices.count {
                    let deviceName = inputDevices[index - 1].name
                    newConfig.setInputDevicePriority(deviceName: deviceName, priority: priority + 1)
                }
            }
            config = newConfig
        }

        // 配置输出设备
        print("\n📝 配置输出设备 (扬声器/耳机) 优先级\n")
        print("可用的输出设备:")
        for (index, device) in outputDevices.enumerated() {
            print("  \(index + 1). \(device.name)")
        }

        print("\n请按优先级顺序输入设备编号，用空格分隔 (例如: 1 3 2):")
        print("留空则跳过输出设备配置")
        if let input = readLine()?.trimmingCharacters(in: .whitespaces), !input.isEmpty {
            let indices = input.split(separator: " ").compactMap { Int($0) }
            var newConfig = config
            newConfig.outputDevices.removeAll()

            for (priority, index) in indices.enumerated() {
                if index > 0 && index <= outputDevices.count {
                    let deviceName = outputDevices[index - 1].name
                    newConfig.setOutputDevicePriority(deviceName: deviceName, priority: priority + 1)
                }
            }
            config = newConfig
        }

        try saveConfig()
        print("\n✅ 配置完成！\n")
        printConfig()
    }
}
