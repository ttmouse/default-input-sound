// AIDEV-NOTE: 可拖拽排序的设备列表视图
import SwiftUI

struct DraggableDeviceList: View {
    @Binding var devices: [DeviceItem]
    @State private var draggingItem: DeviceItem?
    @State private var dragOffset: CGSize = .zero
    @State private var hoveredIndex: Int? = nil
    private let rowHeight: CGFloat = 52
    var onReorder: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            if devices.isEmpty {
                emptyView
            } else {
                ForEach(Array(devices.enumerated()), id: \.element.id) { index, device in
                    DeviceRow(
                        device: device,
                        index: index,
                        isDragging: draggingItem?.id == device.id,
                        isHovered: hoveredIndex == index && draggingItem?.id != device.id,
                        showDivider: index < devices.count - 1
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

                                let currentIndex = devices.firstIndex(where: { $0.id == device.id }) ?? index
                                let targetIndex = calculateTargetIndex(
                                    draggedIndex: currentIndex,
                                    translation: value.translation
                                )

                                hoveredIndex = targetIndex
                            }
                            .onEnded { _ in
                                if let draggingItem = draggingItem,
                                   let currentIndex = devices.firstIndex(where: { $0.id == draggingItem.id }),
                                   let targetIndex = hoveredIndex,
                                   currentIndex != targetIndex {

                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                        devices.move(
                                            fromOffsets: IndexSet(integer: currentIndex),
                                            toOffset: targetIndex > currentIndex ? targetIndex + 1 : targetIndex
                                        )
                                    }
                                }

                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    dragOffset = .zero
                                }

                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                    draggingItem = nil
                                    hoveredIndex = nil
                                    onReorder?()
                                }
                            }
                    )
                }
            }
        }
        .padding(.vertical, 4)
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
        let offset = translation.height
        let steps = Int(round(offset / rowHeight))
        let targetIndex = draggedIndex + steps
        return max(0, min(devices.count - 1, targetIndex))
    }

    private var emptyView: some View {
        VStack(spacing: 6) {
            Image(systemName: "sparkles")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text("暂无可用设备")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
        .padding(.vertical, 12)
    }
}

// MARK: - 设备行视图

struct DeviceRow: View {
    let device: DeviceItem
    let index: Int
    let isDragging: Bool
    let isHovered: Bool
    let showDivider: Bool
    @State private var isMouseHovering = false

    var body: some View {
        HStack(spacing: 14) {
            handle

            Text(device.name)
                .font(.body.weight(.semibold))
                .lineLimit(1)

            Spacer(minLength: 12)

            PriorityBadge(number: index + 1, isDefault: device.isCurrentDefault)
        }
        .frame(height: 52)
        .padding(.horizontal, 12)
        .background(rowBackgroundColor)
        .overlay(alignment: .bottom) {
            if showDivider {
                Rectangle()
                    .fill(Color.white.opacity(0.04))
                    .frame(height: 1)
                    .padding(.leading, 56)
            }
        }
        .contentShape(Rectangle())
        .onHover { hovering in
            isMouseHovering = hovering
        }
    }

    private var rowBackgroundColor: Color {
        if isDragging {
            return Color.white.opacity(0.08)
        } else if isHovered {
            return Color.blue.opacity(0.05)
        } else if isMouseHovering {
            return Color.white.opacity(0.02)
        }
        return Color.clear
    }

    private var handle: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .strokeBorder(Color.white.opacity(isActive ? 0.25 : 0.08), lineWidth: 1)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isActive ? Color.white.opacity(0.12) : Color.clear)
            )
            .frame(width: 30, height: 30)
            .overlay(
                Image(systemName: "line.3.horizontal")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
                    .opacity(isActive ? 0.9 : 0.25)
            )
    }

    private var isActive: Bool {
        isMouseHovering || isDragging
    }
}

struct PriorityBadge: View {
    let number: Int
    let isDefault: Bool

    var body: some View {
        Circle()
            .fill(isDefault ? Color.green.opacity(0.2) : Color.white.opacity(0.08))
            .frame(width: 30, height: 30)
            .overlay(
                Text("#\(number)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isDefault ? Color.green : Color.secondary)
            )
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
