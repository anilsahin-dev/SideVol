import Foundation
import ServiceManagement
import Combine

enum MouseButtonOption: Int, CaseIterable, Identifiable {
    case disabled = -1
    case middle = 2
    case sideBack = 3
    case sideForward = 4
    case button6 = 5
    case button7 = 6
    case button8 = 7

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .disabled: return "Disabled"
        case .middle: return "Middle Click (Button 3)"
        case .sideBack: return "Side Back (Button 4)"
        case .sideForward: return "Side Forward (Button 5)"
        case .button6: return "Extra Button 6"
        case .button7: return "Extra Button 7"
        case .button8: return "Extra Button 8"
        }
    }

    var shortLabel: String {
        switch self {
        case .disabled: return "Off"
        case .middle: return "Middle"
        case .sideBack: return "Back (4)"
        case .sideForward: return "Forward (5)"
        case .button6: return "Btn 6"
        case .button7: return "Btn 7"
        case .button8: return "Btn 8"
        }
    }

    static func displayName(for cgButtonNumber: Int) -> String {
        if let option = MouseButtonOption(rawValue: cgButtonNumber) {
            return option.label
        }
        return "Button \(cgButtonNumber + 1) (CG #\(cgButtonNumber))"
    }
}

@MainActor
final class SettingsStore: ObservableObject {
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let isEnabled = "sidevol.isEnabled"
        static let volumeUpButton = "sidevol.volumeUpButton"
        static let volumeDownButton = "sidevol.volumeDownButton"
        static let muteButton = "sidevol.muteButton"
        static let stepPercent = "sidevol.stepPercent"
        static let consumeEvents = "sidevol.consumeEvents.v2"
        static let holdToRepeat = "sidevol.holdToRepeat"
        static let showHUD = "sidevol.showHUD"
    }

    @Published var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Keys.isEnabled) }
    }

    @Published var volumeUpButton: Int {
        didSet { defaults.set(volumeUpButton, forKey: Keys.volumeUpButton) }
    }

    @Published var volumeDownButton: Int {
        didSet { defaults.set(volumeDownButton, forKey: Keys.volumeDownButton) }
    }

    @Published var muteButton: Int {
        didSet { defaults.set(muteButton, forKey: Keys.muteButton) }
    }

    @Published var stepPercent: Double {
        didSet { defaults.set(stepPercent, forKey: Keys.stepPercent) }
    }

    @Published var consumeEvents: Bool {
        didSet { defaults.set(consumeEvents, forKey: Keys.consumeEvents) }
    }

    @Published var holdToRepeat: Bool {
        didSet { defaults.set(holdToRepeat, forKey: Keys.holdToRepeat) }
    }

    @Published var showHUD: Bool {
        didSet { defaults.set(showHUD, forKey: Keys.showHUD) }
    }

    @Published var launchAtLogin: Bool = false

    init() {
        defaults.register(defaults: [
            Keys.isEnabled: true,
            Keys.volumeUpButton: MouseButtonOption.sideForward.rawValue,
            Keys.volumeDownButton: MouseButtonOption.sideBack.rawValue,
            Keys.muteButton: MouseButtonOption.disabled.rawValue,
            Keys.stepPercent: 6.25,
            Keys.consumeEvents: false,
            Keys.holdToRepeat: true,
            Keys.showHUD: true
        ])

        self.isEnabled = defaults.bool(forKey: Keys.isEnabled)
        self.volumeUpButton = defaults.integer(forKey: Keys.volumeUpButton)
        self.volumeDownButton = defaults.integer(forKey: Keys.volumeDownButton)
        self.muteButton = defaults.integer(forKey: Keys.muteButton)
        self.stepPercent = defaults.double(forKey: Keys.stepPercent)
        self.consumeEvents = defaults.bool(forKey: Keys.consumeEvents)
        self.holdToRepeat = defaults.bool(forKey: Keys.holdToRepeat)
        self.showHUD = defaults.bool(forKey: Keys.showHUD)

        refreshLaunchAtLoginState()
    }

    func swapVolumeButtons() {
        let up = volumeUpButton
        volumeUpButton = volumeDownButton
        volumeDownButton = up
    }

    func refreshLaunchAtLoginState() {
        guard isRunningInAppBundle else {
            launchAtLogin = false
            return
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        guard isRunningInAppBundle else {
            launchAtLogin = false
            return
        }
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = SMAppService.mainApp.status == .enabled
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    var isRunningInAppBundle: Bool {
        Bundle.main.bundleURL.pathExtension == "app"
    }
}
