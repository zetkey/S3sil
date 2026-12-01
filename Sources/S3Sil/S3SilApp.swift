import AppKit
import SwiftUI

@main
struct S3SilApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var app = AppState()

    var body: some Scene {
        Window("S3Sil", id: "main") {
            ContentView()
                .environment(app)
                .focusedSceneValue(\.appState, app)
                .tint(app.resolvedAccent)
        }
        .defaultSize(width: 1240, height: 820)
        .windowResizability(.contentMinSize)
        .commands {
            S3SilCommands()
        }

        Settings {
            AppearanceSettingsView()
                .environment(app)
                .tint(app.resolvedAccent)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        // One window is the product; macOS window tabs would share the single
        // AppState and show identical content in every tab.
        NSWindow.allowsAutomaticWindowTabbing = false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
