import AppKit
import Carbon
import Combine
import DockFoldersCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    let folderStore = FolderStore()
    let settingsManager = SettingsManager()
    let placeholderBuilder = PlaceholderAppBuilder()
    lazy var panelManager = PanelManager(folderStore: folderStore, settingsManager: settingsManager)
    let hotKeyManager = HotKeyManager()

    private var statusItem: NSStatusItem?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        panelManager.start()
        updateStatusItemVisibility()
        syncHotKeys(folders: folderStore.folders)

        settingsManager.$hideMenuBarIcon
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateStatusItemVisibility()
            }
            .store(in: &cancellables)

        folderStore.$folders
            .receive(on: DispatchQueue.main)
            .sink { [weak self] folders in
                self?.syncHotKeys(folders: folders)
            }
            .store(in: &cancellables)
    }

    func applicationWillTerminate(_ notification: Notification) {
        panelManager.stop()
        hotKeyManager.unregisterAll()
    }

    private func syncHotKeys(folders: [DockFolder]) {
        hotKeyManager.unregisterAll()
        let numberKeyCodes: [UInt32] = [
            UInt32(kVK_ANSI_1), UInt32(kVK_ANSI_2), UInt32(kVK_ANSI_3),
            UInt32(kVK_ANSI_4), UInt32(kVK_ANSI_5), UInt32(kVK_ANSI_6),
            UInt32(kVK_ANSI_7), UInt32(kVK_ANSI_8), UInt32(kVK_ANSI_9),
        ]
        var slot = 0
        for folder in folders where folder.settings.keyboardShortcutEnabled {
            guard slot < numberKeyCodes.count else { break }
            let keyCode = numberKeyCodes[slot]
            slot += 1
            hotKeyManager.register(keyCode: keyCode, modifiers: UInt32(cmdKey | shiftKey)) { [weak self] in
                DispatchQueue.main.async {
                    self?.panelManager.execute(action: .toggle, for: folder, dockItemFrame: nil)
                }
            }
        }
    }

    private func updateStatusItemVisibility() {
        if settingsManager.hideMenuBarIcon {
            if let item = statusItem {
                NSStatusBar.system.removeStatusItem(item)
                statusItem = nil
            }
            return
        }

        if statusItem == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            item.button?.image = NSImage(systemSymbolName: "folder.fill", accessibilityDescription: "DockFoldersLocal")
            let menu = NSMenu()
            menu.addItem(withTitle: "Open DockFoldersLocal", action: #selector(openMainWindow), keyEquivalent: "o")
            menu.addItem(NSMenuItem.separator())
            menu.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
            item.menu = menu
            statusItem = item
        }
    }

    @objc private func openMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        for window in NSApp.windows where !(window is NSPanel) {
            window.makeKeyAndOrderFront(nil)
        }
    }
}

@main
struct DockFoldersLocalApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup(DockFoldersBuildInfo.appName) {
            MainWindowView(
                folderStore: appDelegate.folderStore,
                settingsManager: appDelegate.settingsManager,
                placeholderBuilder: appDelegate.placeholderBuilder,
                panelManager: appDelegate.panelManager
            )
        }
    }
}
