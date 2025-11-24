// AIDEV-NOTE: SwiftUI App 入口，创建菜单栏应用
import SwiftUI
import AppKit
import AudioCore

@main
struct AudioDevicePriorityApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var menuBarManager: MenuBarManager?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 隐藏 Dock 图标
        NSApp.setActivationPolicy(.accessory)

        // 创建菜单栏管理器
        menuBarManager = MenuBarManager()
        menuBarManager?.setupMenuBar()
    }

    func applicationWillTerminate(_ notification: Notification) {
        AudioDeviceMonitor.shared.stopMonitoring()
    }
}
