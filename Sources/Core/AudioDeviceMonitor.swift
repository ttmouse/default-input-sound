// AIDEV-NOTE: 音频设备变化监听器，实现自动优先级切换
import Foundation
import CoreAudio

// 设备变化通知名称
public extension Notification.Name {
    static let audioDeviceListChanged = Notification.Name("audioDeviceListChanged")
    static let defaultInputDeviceChanged = Notification.Name("defaultInputDeviceChanged")
    static let defaultOutputDeviceChanged = Notification.Name("defaultOutputDeviceChanged")
}

public class AudioDeviceMonitor {
    public nonisolated(unsafe) static let shared = AudioDeviceMonitor()

    private var isRunning = false
    private var inputDeviceListenerID: AudioObjectID = 0
    private var outputDeviceListenerID: AudioObjectID = 0
    private var deviceListListenerID: AudioObjectID = 0

    private init() {}

    /// 开始监听设备变化
    public func startMonitoring(runLoop: Bool = true) {
        guard !isRunning else {
            print("⚠️ 监听已经在运行中")
            return
        }

        print("🎧 开始监听音频设备变化...")

        // 立即执行一次检查和切换
        checkAndSwitchDevices()

        // 注册设备列表变化监听
        registerDeviceListListener()

        // 注册默认输入设备变化监听
        registerDefaultInputDeviceListener()

        // 注册默认输出设备变化监听
        registerDefaultOutputDeviceListener()

        isRunning = true

        print("✅ 监听已启动")

        if runLoop {
            print("按 Ctrl+C 退出监听\n")
            // 保持程序运行（仅用于命令行工具）
            RunLoop.main.run()
        }
    }

    /// 停止监听
    public func stopMonitoring() {
        guard isRunning else { return }

        print("\n🛑 停止监听...")

        // 移除监听器
        removeDeviceListListener()
        removeDefaultInputDeviceListener()
        removeDefaultOutputDeviceListener()

        isRunning = false
        print("✅ 监听已停止")
    }

    // MARK: - 设备检查和切换

    /// 检查并切换到优先级最高的设备
    public func checkAndSwitchDevices() {
        do {
            let config = ConfigManager.shared.getConfig()

            // 检查输入设备
            try checkAndSwitchInputDevice(config: config)

            // 检查输出设备
            try checkAndSwitchOutputDevice(config: config)

        } catch {
            print("❌ 检查设备失败: \(error)")
        }
    }

    /// 检查并切换输入设备
    private func checkAndSwitchInputDevice(config: AudioDeviceConfig) throws {
        guard !config.inputDevices.isEmpty else { return }

        let currentDevice = try AudioDeviceManager.getDefaultInputDevice()
        let availableDevices = try AudioDeviceManager.getAllDevices(type: .input)

        if let preferredDevice = config.getPreferredInputDevice(availableDevices: availableDevices) {
            // 如果当前设备不是最高优先级设备，则切换
            if currentDevice.id != preferredDevice.id {
                print("🔄 切换输入设备:")
                print("   从: \(currentDevice.name)")
                print("   到: \(preferredDevice.name)")

                try AudioDeviceManager.setDefaultInputDevice(deviceID: preferredDevice.id)
                print("✅ 输入设备已切换\n")
            }
        }
    }

    /// 检查并切换输出设备
    private func checkAndSwitchOutputDevice(config: AudioDeviceConfig) throws {
        guard !config.outputDevices.isEmpty else { return }

        let currentDevice = try AudioDeviceManager.getDefaultOutputDevice()
        let availableDevices = try AudioDeviceManager.getAllDevices(type: .output)

        if let preferredDevice = config.getPreferredOutputDevice(availableDevices: availableDevices) {
            // 如果当前设备不是最高优先级设备，则切换
            if currentDevice.id != preferredDevice.id {
                print("🔄 切换输出设备:")
                print("   从: \(currentDevice.name)")
                print("   到: \(preferredDevice.name)")

                try AudioDeviceManager.setDefaultOutputDevice(deviceID: preferredDevice.id)
                print("✅ 输出设备已切换\n")
            }
        }
    }

    // MARK: - 设备列表监听

    /// 注册设备列表变化监听
    private func registerDeviceListListener() {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        AudioObjectAddPropertyListener(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            deviceListChangedCallback,
            selfPointer
        )
    }

    /// 移除设备列表监听
    private func removeDeviceListListener() {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        AudioObjectRemovePropertyListener(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            deviceListChangedCallback,
            selfPointer
        )
    }

    // MARK: - 默认输入设备监听

    /// 注册默认输入设备变化监听
    private func registerDefaultInputDeviceListener() {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        AudioObjectAddPropertyListener(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            defaultInputDeviceChangedCallback,
            selfPointer
        )
    }

    /// 移除默认输入设备监听
    private func removeDefaultInputDeviceListener() {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        AudioObjectRemovePropertyListener(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            defaultInputDeviceChangedCallback,
            selfPointer
        )
    }

    // MARK: - 默认输出设备监听

    /// 注册默认输出设备变化监听
    private func registerDefaultOutputDeviceListener() {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        AudioObjectAddPropertyListener(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            defaultOutputDeviceChangedCallback,
            selfPointer
        )
    }

    /// 移除默认输出设备监听
    private func removeDefaultOutputDeviceListener() {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        AudioObjectRemovePropertyListener(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            defaultOutputDeviceChangedCallback,
            selfPointer
        )
    }
}

// MARK: - 回调函数

/// 设备列表变化回调
private func deviceListChangedCallback(
    inObjectID: AudioObjectID,
    inNumberAddresses: UInt32,
    inAddresses: UnsafePointer<AudioObjectPropertyAddress>,
    inClientData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let clientData = inClientData else { return noErr }

    let monitor = Unmanaged<AudioDeviceMonitor>.fromOpaque(clientData).takeUnretainedValue()

    print("📢 检测到设备列表变化")

    // 发送通知给 UI
    NotificationCenter.default.post(name: .audioDeviceListChanged, object: nil)

    monitor.checkAndSwitchDevices()

    return noErr
}

/// 默认输入设备变化回调
private func defaultInputDeviceChangedCallback(
    inObjectID: AudioObjectID,
    inNumberAddresses: UInt32,
    inAddresses: UnsafePointer<AudioObjectPropertyAddress>,
    inClientData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let clientData = inClientData else { return noErr }

    let monitor = Unmanaged<AudioDeviceMonitor>.fromOpaque(clientData).takeUnretainedValue()

    print("📢 检测到默认输入设备变化")

    // 发送通知给 UI
    NotificationCenter.default.post(name: .defaultInputDeviceChanged, object: nil)

    // 同步调用检查和切换
    monitor.checkAndSwitchDevices()

    return noErr
}

/// 默认输出设备变化回调
private func defaultOutputDeviceChangedCallback(
    inObjectID: AudioObjectID,
    inNumberAddresses: UInt32,
    inAddresses: UnsafePointer<AudioObjectPropertyAddress>,
    inClientData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let clientData = inClientData else { return noErr }

    let monitor = Unmanaged<AudioDeviceMonitor>.fromOpaque(clientData).takeUnretainedValue()

    print("📢 检测到默认输出设备变化")

    // 发送通知给 UI
    NotificationCenter.default.post(name: .defaultOutputDeviceChanged, object: nil)

    // 同步调用检查和切换
    monitor.checkAndSwitchDevices()

    return noErr
}
