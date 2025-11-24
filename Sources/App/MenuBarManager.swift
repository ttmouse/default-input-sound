// AIDEV-NOTE: 菜单栏管理器，管理系统菜单栏图标和弹出窗口
import SwiftUI
import AppKit

@MainActor
class MenuBarManager: NSObject {
    var statusItem: NSStatusItem?
    var popover: NSPopover?
    var menu: NSMenu?

    func setupMenuBar() {
        // 创建状态栏图标
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            // 使用 SF Symbol 图标
            button.image = NSImage(systemSymbolName: "speaker.wave.3", accessibilityDescription: "音频设备优先级")
            button.action = #selector(handleLeftClick)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.target = self
        }

        // 创建右键菜单
        menu = NSMenu()

        // 添加"显示面板"菜单项
        let showItem = NSMenuItem(title: "显示面板", action: #selector(showPopover), keyEquivalent: "")
        showItem.target = self
        menu?.addItem(showItem)

        menu?.addItem(NSMenuItem.separator())

        // 添加"退出"菜单项
        let quitItem = NSMenuItem(title: "退出", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu?.addItem(quitItem)

        // 创建 popover
        popover = NSPopover()
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(rootView: MainView())
    }

    @objc func handleLeftClick() {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            // 右键点击 - 显示菜单
            showMenu()
        } else {
            // 左键点击 - 切换 popover
            togglePopover()
        }
    }

    @objc func showMenu() {
        guard let button = statusItem?.button, let menu = menu else { return }
        statusItem?.menu = menu
        button.performClick(nil)
        statusItem?.menu = nil
    }

    @objc func showPopover() {
        guard let button = statusItem?.button else { return }
        popover?.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func togglePopover() {
        guard let button = statusItem?.button else { return }

        if let popover = popover {
            if popover.isShown {
                popover.performClose(nil)
            } else {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                // 激活应用以确保 popover 能够接收事件
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }

    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
