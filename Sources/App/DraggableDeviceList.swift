// AIDEV-NOTE: 可拖拽排序的设备列表视图
import SwiftUI

struct DraggableDeviceList: View {
    @Binding var devices: [DeviceItem]
    @State private var draggingItem: DeviceItem?
    @State private var dragOffset: CGSize = .zero
    @State private var hoveredIndex: Int? = nil
    var onReorder: (() -> Void)?

    var body: some View {
        VStack(spacing: 3) {
            if devices.isEmpty {
                emptyView
            } else {
                ForEach(Array(devices.enumerated()), id: \.element.id) { index, device in
                    DeviceRow(
                        device: device,
                        index: index,
                        isDragging: draggingItem?.id == device.id,
                        isHovered: hoveredIndex == index && draggingItem?.id != device.id
                    )
                    .offset(y: offsetForItem(device: device, index: index))
                    .zIndex(draggingItem?.id == device.id ? 1 : 0)
                    .gesture(
                        DragGesture(minimumDistance: 5)
                            .onChanged { value in
                                if draggingItem == nil {
                                    draggingItem = device
                                }
                                dragOffset = value.translation

                                // 计算悬停位置
                                let currentIndex = devices.firstIndex(where: { $0.id == device.id }) ?? index
                                let targetIndex = calculateTargetIndex(
                                    draggedIndex: currentIndex,
                                    translation: value.translation
                                )

                                hoveredIndex = targetIndex
                            }
                            .onEnded { _ in
                                // 执行最终排序
                                if let draggingItem = draggingItem,
                                   let currentIndex = devices.firstIndex(where: { $0.id == draggingItem.id }),
                                   let targetIndex = hoveredIndex,
                                   currentIndex != targetIndex {

                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                        devices.move(
                                            fromOffsets: IndexSet(integer: currentIndex),
                                            toOffset: targetIndex > currentIndex ? targetIndex + 1 : targetIndex
                                        )
                                    }
                                }

                                // 重置状态
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    dragOffset = .zero
                                }

                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    draggingItem = nil
                                    hoveredIndex = nil
                                    onReorder?()
                                }
                            }
                    )
                }
            }
        }
        .padding(.horizontal, 8)
    }

    private func offsetForItem(device: DeviceItem, index: Int) -> CGFloat {
        // 如果是被拖拽的项目，返回拖拽偏移
        if draggingItem?.id == device.id {
            return dragOffset.height
        }

        // 如果有悬停目标，调整其他项目位置
        if let draggedItem = draggingItem,
           let hoveredIdx = hoveredIndex,
           let draggedIdx = devices.firstIndex(where: { $0.id == draggedItem.id }) {

            let rowHeight: CGFloat = 32

            if draggedIdx < hoveredIdx {
                // 向下拖拽：draggedIdx 到 hoveredIdx 之间的项目向上移动
                if index > draggedIdx && index <= hoveredIdx {
                    return -rowHeight
                }
            } else if draggedIdx > hoveredIdx {
                // 向上拖拽：hoveredIdx 到 draggedIdx 之间的项目向下移动
                if index >= hoveredIdx && index < draggedIdx {
                    return rowHeight
                }
            }
        }

        return 0
    }

    private func calculateTargetIndex(draggedIndex: Int, translation: CGSize) -> Int {
        let rowHeight: CGFloat = 32
        let offset = translation.height
        let steps = Int(round(offset / rowHeight))
        let targetIndex = draggedIndex + steps
        return max(0, min(devices.count - 1, targetIndex))
    }

    private var emptyView: some View {
        VStack(spacing: 10) {
            Image(systemName: "speaker.slash")
                .font(.largeTitle)
                .foregroundColor(.secondary)

            Text("未找到设备")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - 设备行视图

struct DeviceRow: View {
    let device: DeviceItem
    let index: Int
    let isDragging: Bool
    let isHovered: Bool
    @State private var isMouseHovering = false

    var body: some View {
        HStack(spacing: 8) {
            // 拖拽把手
            Image(systemName: "line.3.horizontal")
                .foregroundColor(isMouseHovering || isDragging ? .primary : .secondary)
                .font(.caption2)

            // 优先级编号
            ZStack {
                Circle()
                    .fill(priorityColor)
                    .frame(width: 20, height: 20)

                Text("\(index + 1)")
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
            }

            // 设备名称
            HStack(spacing: 5) {
                Text(device.name)
                    .font(.caption)
                    .lineLimit(1)

                if device.isCurrentDefault {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.caption2)
                        .help("当前默认设备")
                }
            }

            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 5)
                .fill(
                    isDragging ? Color.blue.opacity(0.1) :
                    (isHovered ? Color.blue.opacity(0.05) :
                    (isMouseHovering ? Color.gray.opacity(0.08) : Color.clear))
                )
        )
        .shadow(color: isDragging ? Color.black.opacity(0.2) : Color.clear, radius: 8, x: 0, y: 4)
        .onHover { hovering in
            isMouseHovering = hovering
        }
    }

    private var priorityColor: Color {
        if device.priority != nil {
            return Color.blue
        }
        return Color.gray.opacity(0.5)
    }
}

// MARK: - 预览

#Preview {
    @Previewable @State var devices: [DeviceItem] = [
        DeviceItem(id: 1, name: "BOYA K5 RX", uid: "uid1", priority: 1, isCurrentDefault: true),
        DeviceItem(id: 2, name: "MacBook Pro Microphone", uid: "uid2", priority: 2, isCurrentDefault: false),
        DeviceItem(id: 3, name: "AirPods Pro", uid: "uid3", priority: 3, isCurrentDefault: false),
        DeviceItem(id: 4, name: "External Microphone", uid: "uid4", priority: nil, isCurrentDefault: false)
    ]

    return DraggableDeviceList(devices: $devices)
        .frame(width: 500)
        .padding()
}
