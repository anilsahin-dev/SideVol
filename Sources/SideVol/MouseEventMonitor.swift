import Foundation
import AppKit
import CoreGraphics
import ApplicationServices
import Combine

@MainActor
final class MouseEventMonitor: ObservableObject {
    @Published private(set) var isInputMonitoringGranted: Bool = false
    @Published private(set) var isAccessibilityGranted: Bool = false
    @Published private(set) var isTapActive: Bool = false
    @Published private(set) var lastDetectedButton: Int?

    private let settings: SettingsStore
    private let audio: AudioController

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var permissionPollTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    private var repeatDelayWorkItem: DispatchWorkItem?
    private var repeatTimer: Timer?
    private var activeHeldButton: Int?

    var hasRequiredPermission: Bool {
        settings.consumeEvents ? isAccessibilityGranted : isInputMonitoringGranted
    }

    init(settings: SettingsStore, audio: AudioController) {
        self.settings = settings
        self.audio = audio

        settings.$consumeEvents
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.restartTapForCurrentMode()
            }
            .store(in: &cancellables)

        refreshPermissionAndStart()
    }

    func refreshPermissionAndStart() {
        isInputMonitoringGranted = CGPreflightListenEventAccess()
        isAccessibilityGranted = AXIsProcessTrusted()

        if hasRequiredPermission {
            stopPermissionPolling()
            if eventTap == nil {
                startEventTap()
            }
        } else {
            stopEventTap()
            startPermissionPolling()
        }
    }

    func restartTapForCurrentMode() {
        stopRepeat()
        stopEventTap()
        refreshPermissionAndStart()
    }

    func requestInputMonitoringPermission() {
        NSApp.activate(ignoringOtherApps: true)
        let granted = CGRequestListenEventAccess()
        isInputMonitoringGranted = granted
        if granted {
            refreshPermissionAndStart()
        } else {
            openInputMonitoringSettings()
            startPermissionPolling()
        }
    }

    func openInputMonitoringSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }

    func requestAccessibilityPermission() {
        NSApp.activate(ignoringOtherApps: true)
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)
        isAccessibilityGranted = trusted
        if trusted {
            refreshPermissionAndStart()
        } else {
            openAccessibilitySettings()
            startPermissionPolling()
        }
    }

    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func revealAppInFinder() {
        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
    }

    func stop() {
        stopRepeat()
        stopPermissionPolling()
        stopEventTap()
    }

    private func startPermissionPolling() {
        guard permissionPollTimer == nil else { return }
        permissionPollTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isInputMonitoringGranted = CGPreflightListenEventAccess()
                self.isAccessibilityGranted = AXIsProcessTrusted()
                if self.hasRequiredPermission {
                    self.stopPermissionPolling()
                    self.startEventTap()
                }
            }
        }
    }

    private func stopPermissionPolling() {
        permissionPollTimer?.invalidate()
        permissionPollTimer = nil
    }

    private func startEventTap() {
        guard eventTap == nil else { return }

        let mask: CGEventMask =
            (1 << CGEventType.otherMouseDown.rawValue) |
            (1 << CGEventType.otherMouseUp.rawValue) |
            (1 << CGEventType.otherMouseDragged.rawValue)

        let tapOptions: CGEventTapOptions = settings.consumeEvents ? .defaultTap : .listenOnly
        let userInfo = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: tapOptions,
            eventsOfInterest: mask,
            callback: { proxy, type, event, refcon in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                let monitor = Unmanaged<MouseEventMonitor>.fromOpaque(refcon).takeUnretainedValue()
                return monitor.handleEvent(proxy: proxy, type: type, event: event)
            },
            userInfo: userInfo
        ) else {
            isTapActive = false
            return
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        self.eventTap = tap
        self.runLoopSource = source
        self.isTapActive = true
    }

    private func stopEventTap() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
        isTapActive = false
    }

    private enum ButtonAction {
        case volumeUp
        case volumeDown
        case mute
    }

    private func action(for buttonNumber: Int) -> ButtonAction? {
        guard settings.isEnabled else { return nil }
        if buttonNumber == settings.volumeUpButton && settings.volumeUpButton >= 0 {
            return .volumeUp
        }
        if buttonNumber == settings.volumeDownButton && settings.volumeDownButton >= 0 {
            return .volumeDown
        }
        if buttonNumber == settings.muteButton && settings.muteButton >= 0 {
            return .mute
        }
        return nil
    }

    private func executeAction(_ action: ButtonAction) {
        let step = Float(settings.stepPercent / 100.0)
        switch action {
        case .volumeUp:
            audio.adjustVolume(by: step, showHUD: settings.showHUD)
        case .volumeDown:
            audio.adjustVolume(by: -step, showHUD: settings.showHUD)
        case .mute:
            audio.toggleMute(showHUD: settings.showHUD)
        }
    }

    private func startRepeat(for buttonNumber: Int, action: ButtonAction) {
        stopRepeat()
        guard settings.holdToRepeat, action != .mute else { return }

        activeHeldButton = buttonNumber
        let workItem = DispatchWorkItem { [weak self] in
            guard let self, self.activeHeldButton == buttonNumber else { return }
            self.repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.09, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.activeHeldButton == buttonNumber, self.settings.isEnabled else {
                        self?.stopRepeat()
                        return
                    }
                    self.executeAction(action)
                }
            }
        }
        repeatDelayWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: workItem)
    }

    private func stopRepeat() {
        repeatDelayWorkItem?.cancel()
        repeatDelayWorkItem = nil
        repeatTimer?.invalidate()
        repeatTimer = nil
        activeHeldButton = nil
    }

    private func handleEvent(
        proxy: CGEventTapProxy,
        type: CGEventType,
        event: CGEvent
    ) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        let buttonNumber = Int(event.getIntegerValueField(.mouseEventButtonNumber))

        if type == .otherMouseDown {
            lastDetectedButton = buttonNumber
            if let mapped = action(for: buttonNumber) {
                executeAction(mapped)
                startRepeat(for: buttonNumber, action: mapped)
                return settings.consumeEvents ? nil : Unmanaged.passUnretained(event)
            }
        } else if type == .otherMouseUp {
            if activeHeldButton == buttonNumber {
                stopRepeat()
            }
            if action(for: buttonNumber) != nil {
                return settings.consumeEvents ? nil : Unmanaged.passUnretained(event)
            }
        } else if type == .otherMouseDragged {
            if action(for: buttonNumber) != nil {
                return settings.consumeEvents ? nil : Unmanaged.passUnretained(event)
            }
        }

        return Unmanaged.passUnretained(event)
    }
}
