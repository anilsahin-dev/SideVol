import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}

@main
struct SideVolApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @StateObject private var settings: SettingsStore
    @StateObject private var audio: AudioController
    @StateObject private var monitor: MouseEventMonitor

    init() {
        let settingsStore = SettingsStore()
        let audioController = AudioController()
        let eventMonitor = MouseEventMonitor(settings: settingsStore, audio: audioController)

        _settings = StateObject(wrappedValue: settingsStore)
        _audio = StateObject(wrappedValue: audioController)
        _monitor = StateObject(wrappedValue: eventMonitor)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(settings: settings, audio: audio, monitor: monitor)
        } label: {
            Image(systemName: menuBarIcon)
                .symbolRenderingMode(.hierarchical)
        }
        .menuBarExtraStyle(.window)
    }

    private var menuBarIcon: String {
        if !monitor.isAccessibilityGranted {
            return "exclamationmark.triangle.fill"
        }
        if !settings.isEnabled {
            return "speaker.slash"
        }
        return audio.menuBarSymbolName
    }
}
