// AIDEV-NOTE: 主界面视图，包含设备列表和控制按钮
import SwiftUI
import AudioCore

struct MainView: View {
    @StateObject private var viewModel = MainViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // 标题栏
            headerView

            Divider()

            // 内容区域
            ScrollView {
                VStack(spacing: 12) {
                    // 输入设备列表
                    deviceSection(
                        title: "输入设备 (麦克风)",
                        icon: "mic.fill",
                        devices: $viewModel.inputDevices
                    )

                    Divider()

                    // 输出设备列表
                    deviceSection(
                        title: "输出设备 (扬声器/耳机)",
                        icon: "speaker.wave.3.fill",
                        devices: $viewModel.outputDevices
                    )
                }
                .padding(12)
            }
            .frame(maxHeight: 500)

            Divider()

            // 底部控制栏
            bottomControlView
        }
        .frame(width: 320)
        .fixedSize(horizontal: true, vertical: true)
        .onAppear {
            viewModel.loadDevices()
        }
    }

    // MARK: - 标题栏

    private var headerView: some View {
        HStack {
            Image(systemName: "speaker.wave.3.fill")
                .font(.title3)
                .foregroundColor(.blue)

            Text("音频设备优先级")
                .font(.headline)

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(NSColor.controlBackgroundColor))
    }

    // MARK: - 设备列表区域

    private func deviceSection(title: String, icon: String, devices: Binding<[DeviceItem]>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundColor(.blue)
                    .font(.subheadline)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
            .padding(.horizontal, 8)

            DraggableDeviceList(devices: devices, onReorder: {
                viewModel.autoSaveConfiguration()
            })
                .frame(minHeight: 120)
        }
    }

    // MARK: - 底部控制栏

    private var bottomControlView: some View {
        HStack {
            // 虚拟设备显示切换
            Button(action: {
                viewModel.toggleShowVirtualDevices()
            }) {
                Image(systemName: viewModel.showVirtualDevices ? "eye" : "eye.slash")
                    .foregroundColor(.secondary)
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .help(viewModel.showVirtualDevices ? "隐藏虚拟设备" : "显示虚拟设备")

            Spacer()

            // 开始/停止监听按钮 - 重新设计
            MonitoringButton(isMonitoring: viewModel.isMonitoring) {
                viewModel.toggleMonitoring()
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(NSColor.controlBackgroundColor))
    }
}

// MARK: - 自定义监听按钮

struct MonitoringButton: View {
    let isMonitoring: Bool
    let action: () -> Void
    @State private var isHovering = false
    @State private var pulseAnimation = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: isMonitoring ? "stop.circle.fill" : "play.circle.fill")
                    .font(.body)
                Text(isMonitoring ? "停止监听" : "开始监听")
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: isMonitoring
                                ? [Color.red.opacity(0.8), Color.red]
                                : [Color.green.opacity(0.7), Color.green],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: (isMonitoring ? Color.red : Color.green).opacity(0.3), radius: 6, x: 0, y: 3)
                    .scaleEffect(isHovering ? 1.05 : 1.0)
                    .opacity(pulseAnimation && isMonitoring ? 0.8 : 1.0)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovering = hovering
            }
        }
        .onAppear {
            if isMonitoring {
                startPulseAnimation()
            }
        }
        .onChange(of: isMonitoring) { _, newValue in
            if newValue {
                startPulseAnimation()
            } else {
                pulseAnimation = false
            }
        }
    }

    private func startPulseAnimation() {
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
            pulseAnimation = true
        }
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
