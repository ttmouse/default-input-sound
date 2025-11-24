// AIDEV-NOTE: 主界面视图，包含设备列表和控制按钮
import SwiftUI
import AudioCore

struct MainView: View {
    @StateObject private var viewModel = MainViewModel()
    private let twitterURL = URL(string: "https://twitter.com/ttmouse")!

    var body: some View {
        contentStack
            .padding(18)
            .frame(minWidth: 340, idealWidth: 400)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            viewModel.loadDevices()
        }
    }

    private var contentStack: some View {
        VStack(spacing: 16) {
            virtualDeviceToggle

            deviceSection(
                title: "输入设备",
                subtitle: "拖拽重新排序麦克风优先级",
                icon: "mic.fill",
                devices: $viewModel.inputDevices
            )

            deviceSection(
                title: "输出设备",
                subtitle: "按优先级锁定扬声器 / 耳机",
                icon: "speaker.wave.3.fill",
                devices: $viewModel.outputDevices
            )

            footerLink
        }
    }

    private var virtualDeviceToggle: some View {
        HStack {
            Text("显示虚拟设备")
                .font(.subheadline.weight(.semibold))

            Spacer()

            Toggle("", isOn: showVirtualDevicesBinding)
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: Color.blue))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.white.opacity(0.04))
                )
        )
    }

    private var footerLink: some View {
        HStack(spacing: 10) {
            Spacer()
            FooterLink(
                title: "@ttmouse",
                icon: "link",
                url: twitterURL
            )

            FooterLink(
                title: "GitHub",
                icon: "chevron.left.slash.chevron.right",
                url: URL(string: "https://github.com/ttmouse/default-input-sound")!
            )
        }
        .padding(.top, 4)
    }

    // MARK: - 设备列表区域

    private func deviceSection(
        title: String,
        subtitle: String,
        icon: String,
        devices: Binding<[DeviceItem]>
    ) -> some View {
        SettingsCard(
            title: title,
            subtitle: subtitle,
            icon: icon,
            fullWidthContent: true
        ) {
            DraggableDeviceList(
                devices: devices,
                onReorder: {
                    viewModel.autoSaveConfiguration()
                }
            )
            .frame(minHeight: 140)
        }
    }

    private var showVirtualDevicesBinding: Binding<Bool> {
        Binding(
            get: { viewModel.showVirtualDevices },
            set: { newValue in
                guard newValue != viewModel.showVirtualDevices else { return }
                viewModel.toggleShowVirtualDevices()
            }
        )
    }
}

// MARK: - 设置卡片

struct SettingsCard<Content: View>: View {
    let title: String
    let subtitle: String
    let icon: String
    let fullWidthContent: Bool
    private let contentBuilder: () -> Content

    init(
        title: String,
        subtitle: String,
        icon: String,
        fullWidthContent: Bool = false,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.fullWidthContent = fullWidthContent
        self.contentBuilder = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.05))
                        .frame(width: 32, height: 32)

                    Image(systemName: icon)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            contentBuilder()
                .padding(.horizontal, fullWidthContent ? -18 : 0)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.white.opacity(0.04))
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct FooterLink: View {
    let title: String
    let icon: String
    let url: URL

    var body: some View {
        Link(destination: url) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(Color.white.opacity(0.03))
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.04))
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - ViewModel

@MainActor
class MainViewModel: ObservableObject {
    @Published var inputDevices: [DeviceItem] = []
    @Published var outputDevices: [DeviceItem] = []
    @Published var isMonitoring: Bool = false
    @Published var showVirtualDevices: Bool = false

    init() {
        loadDevices()
        // 默认开启监听
        toggleMonitoring()
        // 监听设备变化通知
        setupDeviceChangeObserver()
    }

    private func setupDeviceChangeObserver() {
        // 监听设备列表变化
        NotificationCenter.default.addObserver(
            forName: .audioDeviceListChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.loadDevices()
            }
        }

        // 监听默认输入设备变化
        NotificationCenter.default.addObserver(
            forName: .defaultInputDeviceChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.loadDevices()
            }
        }

        // 监听默认输出设备变化
        NotificationCenter.default.addObserver(
            forName: .defaultOutputDeviceChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.loadDevices()
            }
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func loadDevices() {
        do {
            // 加载当前配置
            let config = ConfigManager.shared.getConfig()

            // 获取所有输入设备
            let allInputDevices = try AudioDeviceManager.getAllDevices(type: .input)
            let currentInput = try? AudioDeviceManager.getDefaultInputDevice()

            // 构建输入设备列表
            inputDevices = buildDeviceList(
                from: allInputDevices,
                priorities: config.inputDevices,
                currentDevice: currentInput
            )

            // 获取所有输出设备
            let allOutputDevices = try AudioDeviceManager.getAllDevices(type: .output)
            let currentOutput = try? AudioDeviceManager.getDefaultOutputDevice()

            // 构建输出设备列表
            outputDevices = buildDeviceList(
                from: allOutputDevices,
                priorities: config.outputDevices,
                currentDevice: currentOutput
            )
        } catch {
            // 静默处理错误
        }
    }

    private func buildDeviceList(
        from devices: [AudioDevice],
        priorities: [DevicePriority],
        currentDevice: AudioDevice?
    ) -> [DeviceItem] {
        // 创建设备项列表
        var items = devices.map { device in
            let priority = priorities.first { device.name.contains($0.deviceName) }
            return DeviceItem(
                id: device.id,
                name: device.name,
                uid: device.uid,
                priority: priority?.priority,
                isCurrentDefault: device.id == currentDevice?.id
            )
        }

        // 根据 showVirtualDevices 设置过滤虚拟设备
        if !showVirtualDevices {
            items = items.filter { !isVirtualDevice($0.name) }
        }

        // 排序：有优先级的在前，按优先级排序；无优先级的在后，按名称排序
        items.sort { a, b in
            switch (a.priority, b.priority) {
            case let (p1?, p2?):
                return p1 < p2
            case (_?, nil):
                return true
            case (nil, _?):
                return false
            case (nil, nil):
                return a.name < b.name
            }
        }

        return items
    }

    // AIDEV-NOTE: 检测虚拟音频设备的常见模式
    private func isVirtualDevice(_ deviceName: String) -> Bool {
        let virtualDevicePatterns = [
            "BlackHole",
            "iFlyrecAudioDevice",
            "WeMeet Audio Device",
            "Jump Desktop Audio",
            "Jump Desktop Microphone",
            "Steam Streaming",
            "ZoomAudioDevice",
            "Microsoft Teams Audio",
            "Aggregate Device",
            "Multi-Output Device",
            "Soundflower",
            "Loopback Audio",
            "VB-Cable",
            "虚拟"
        ]

        return virtualDevicePatterns.contains { pattern in
            deviceName.contains(pattern)
        }
    }

    func toggleShowVirtualDevices() {
        showVirtualDevices.toggle()
        loadDevices()
    }

    func autoSaveConfiguration() {
        // 构建新配置
        var newConfig = AudioDeviceConfig()

        // 保存输入设备优先级
        for (index, device) in inputDevices.enumerated() {
            newConfig.setInputDevicePriority(deviceName: device.name, priority: index + 1)
        }

        // 保存输出设备优先级
        for (index, device) in outputDevices.enumerated() {
            newConfig.setOutputDevicePriority(deviceName: device.name, priority: index + 1)
        }

        do {
            try ConfigManager.shared.updateConfig(newConfig)
        } catch {
            // 静默处理错误
        }
    }

    func toggleMonitoring() {
        if isMonitoring {
            AudioDeviceMonitor.shared.stopMonitoring()
            isMonitoring = false
        } else {
            AudioDeviceMonitor.shared.startMonitoring(runLoop: false)
            isMonitoring = true
        }
    }
}

// MARK: - 设备数据模型

struct DeviceItem: Identifiable, Hashable {
    let id: UInt32
    var name: String
    var uid: String
    var priority: Int?
    var isCurrentDefault: Bool

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: DeviceItem, rhs: DeviceItem) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - 预览

#Preview {
    MainView()
}
