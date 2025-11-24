// AIDEV-NOTE: 音频设备管理核心模块，使用 CoreAudio 框架
import Foundation
import CoreAudio

public enum AudioDeviceType {
    case input
    case output
}

public struct AudioDevice {
    public let id: AudioDeviceID
    public let name: String
    public let uid: String

    public var description: String {
        return "\(name) (ID: \(id), UID: \(uid))"
    }
}

public class AudioDeviceManager {

    // MARK: - 获取所有音频设备

    /// 获取系统中所有的音频设备 ID
    public static func getAllDeviceIDs() throws -> [AudioDeviceID] {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var dataSize: UInt32 = 0
        var status = AudioObjectGetPropertyDataSize(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            0,
            nil,
            &dataSize
        )

        guard status == noErr else {
            throw NSError(domain: "AudioDeviceManager", code: Int(status),
                         userInfo: [NSLocalizedDescriptionKey: "Failed to get device list size"])
        }

        let deviceCount = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var deviceIDs = [AudioDeviceID](repeating: 0, count: deviceCount)

        status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            0,
            nil,
            &dataSize,
            &deviceIDs
        )

        guard status == noErr else {
            throw NSError(domain: "AudioDeviceManager", code: Int(status),
                         userInfo: [NSLocalizedDescriptionKey: "Failed to get device list"])
        }

        return deviceIDs
    }

    /// 获取设备名称
    public static func getDeviceName(deviceID: AudioDeviceID) throws -> String {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceNameCFString,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var dataSize = UInt32(MemoryLayout<CFString>.size)
        var deviceName: Unmanaged<CFString>?

        let status = withUnsafeMutablePointer(to: &deviceName) {
            AudioObjectGetPropertyData(
                deviceID,
                &propertyAddress,
                0,
                nil,
                &dataSize,
                $0
            )
        }

        guard status == noErr, let name = deviceName?.takeUnretainedValue() else {
            throw NSError(domain: "AudioDeviceManager", code: Int(status),
                         userInfo: [NSLocalizedDescriptionKey: "Failed to get device name"])
        }

        return name as String
    }

    /// 获取设备 UID
    public static func getDeviceUID(deviceID: AudioDeviceID) throws -> String {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceUID,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var dataSize = UInt32(MemoryLayout<CFString>.size)
        var deviceUID: Unmanaged<CFString>?

        let status = withUnsafeMutablePointer(to: &deviceUID) {
            AudioObjectGetPropertyData(
                deviceID,
                &propertyAddress,
                0,
                nil,
                &dataSize,
                $0
            )
        }

        guard status == noErr, let uid = deviceUID?.takeUnretainedValue() else {
            throw NSError(domain: "AudioDeviceManager", code: Int(status),
                         userInfo: [NSLocalizedDescriptionKey: "Failed to get device UID"])
        }

        return uid as String
    }

    /// 检查设备是否有输入通道
    public static func hasInputChannels(deviceID: AudioDeviceID) -> Bool {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )

        var dataSize: UInt32 = 0
        let status = AudioObjectGetPropertyDataSize(
            deviceID,
            &propertyAddress,
            0,
            nil,
            &dataSize
        )

        guard status == noErr else { return false }

        let bufferList = UnsafeMutablePointer<AudioBufferList>.allocate(capacity: 1)
        defer { bufferList.deallocate() }

        let status2 = AudioObjectGetPropertyData(
            deviceID,
            &propertyAddress,
            0,
            nil,
            &dataSize,
            bufferList
        )

        guard status2 == noErr else { return false }

        let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
        return buffers.reduce(0) { $0 + $1.mNumberChannels } > 0
    }

    /// 检查设备是否有输出通道
    public static func hasOutputChannels(deviceID: AudioDeviceID) -> Bool {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        var dataSize: UInt32 = 0
        let status = AudioObjectGetPropertyDataSize(
            deviceID,
            &propertyAddress,
            0,
            nil,
            &dataSize
        )

        guard status == noErr else { return false }

        let bufferList = UnsafeMutablePointer<AudioBufferList>.allocate(capacity: 1)
        defer { bufferList.deallocate() }

        let status2 = AudioObjectGetPropertyData(
            deviceID,
            &propertyAddress,
            0,
            nil,
            &dataSize,
            bufferList
        )

        guard status2 == noErr else { return false }

        let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
        return buffers.reduce(0) { $0 + $1.mNumberChannels } > 0
    }

    /// 获取所有音频设备（可以过滤输入/输出）
    public static func getAllDevices(type: AudioDeviceType? = nil) throws -> [AudioDevice] {
        let deviceIDs = try getAllDeviceIDs()

        return try deviceIDs.compactMap { deviceID in
            let name = try getDeviceName(deviceID: deviceID)
            let uid = try getDeviceUID(deviceID: deviceID)

            // 根据类型过滤
            if let type = type {
                switch type {
                case .input:
                    guard hasInputChannels(deviceID: deviceID) else { return nil }
                case .output:
                    guard hasOutputChannels(deviceID: deviceID) else { return nil }
                }
            }

            return AudioDevice(id: deviceID, name: name, uid: uid)
        }
    }

    // MARK: - 获取和设置默认设备

    /// 获取当前默认输入设备
    public static func getDefaultInputDevice() throws -> AudioDevice {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var deviceID: AudioDeviceID = 0
        var dataSize = UInt32(MemoryLayout<AudioDeviceID>.size)

        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            0,
            nil,
            &dataSize,
            &deviceID
        )

        guard status == noErr else {
            throw NSError(domain: "AudioDeviceManager", code: Int(status),
                         userInfo: [NSLocalizedDescriptionKey: "Failed to get default input device"])
        }

        let name = try getDeviceName(deviceID: deviceID)
        let uid = try getDeviceUID(deviceID: deviceID)

        return AudioDevice(id: deviceID, name: name, uid: uid)
    }

    /// 获取当前默认输出设备
    public static func getDefaultOutputDevice() throws -> AudioDevice {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var deviceID: AudioDeviceID = 0
        var dataSize = UInt32(MemoryLayout<AudioDeviceID>.size)

        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            0,
            nil,
            &dataSize,
            &deviceID
        )

        guard status == noErr else {
            throw NSError(domain: "AudioDeviceManager", code: Int(status),
                         userInfo: [NSLocalizedDescriptionKey: "Failed to get default output device"])
        }

        let name = try getDeviceName(deviceID: deviceID)
        let uid = try getDeviceUID(deviceID: deviceID)

        return AudioDevice(id: deviceID, name: name, uid: uid)
    }

    /// 设置默认输入设备
    public static func setDefaultInputDevice(deviceID: AudioDeviceID) throws {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var deviceIDCopy = deviceID
        let dataSize = UInt32(MemoryLayout<AudioDeviceID>.size)

        let status = AudioObjectSetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            0,
            nil,
            dataSize,
            &deviceIDCopy
        )

        guard status == noErr else {
            throw NSError(domain: "AudioDeviceManager", code: Int(status),
                         userInfo: [NSLocalizedDescriptionKey: "Failed to set default input device"])
        }
    }

    /// 设置默认输出设备
    public static func setDefaultOutputDevice(deviceID: AudioDeviceID) throws {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var deviceIDCopy = deviceID
        let dataSize = UInt32(MemoryLayout<AudioDeviceID>.size)

        let status = AudioObjectSetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            0,
            nil,
            dataSize,
            &deviceIDCopy
        )

        guard status == noErr else {
            throw NSError(domain: "AudioDeviceManager", code: Int(status),
                         userInfo: [NSLocalizedDescriptionKey: "Failed to set default output device"])
        }
    }
}
