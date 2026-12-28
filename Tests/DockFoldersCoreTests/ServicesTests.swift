import Testing
@testable import DockFoldersCore

@Test func instantScannerFindsSystemApps() {
    let sets = InstantScanner.scanInstalledInstants()
    #expect(!sets.isEmpty)
}

@Test func hotKeyManagerLifecycle() {
    let manager = HotKeyManager()
    manager.unregisterAll()
}
