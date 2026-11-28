import SwiftUI

struct MenuBarView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var audio: AudioController
    @ObservedObject var monitor: MouseEventMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            headerSection

            if !monitor.hasRequiredPermission {
                permissionBanner
            }

            volumeCard

            Divider()

            mappingSection

            Divider()

            preferencesSection

            Divider()

            footerSection
        }
        .padding(14)
        .frame(width: 310)
    }

    // MARK: - Sections

    private var headerSection: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(settings.isEnabled && monitor.isTapActive ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.14))
                    .frame(width: 32, height: 32)
                Image(systemName: "computermouse.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(settings.isEnabled && monitor.isTapActive ? Color.accentColor : Color.secondary)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text("SideVol")
                    .font(.system(size: 14, weight: .semibold))
                HStack(spacing: 5) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 6, height: 6)
                    Text(statusText)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Toggle("", isOn: $settings.isEnabled)
                .toggleStyle(.switch)
                .labelsHidden()
        }
    }

    private var statusColor: Color {
        if !monitor.hasRequiredPermission { return .orange }
        if !settings.isEnabled { return .secondary }
        return monitor.isTapActive ? .green : .orange
    }

    private var statusText: String {
        if !monitor.hasRequiredPermission { return "Permission needed" }
        if !settings.isEnabled { return "Paused" }
        return monitor.isTapActive ? "Active" : "Starting..."
    }

    private var permissionBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "hand.raised.fill")
                    .foregroundStyle(.orange)
                Text(settings.consumeEvents ? "Accessibility Permission Required" : "Input Monitoring Required")
                    .font(.system(size: 12, weight: .semibold))
            }

            Text(
                settings.consumeEvents
                    ? "Blocking browser Back/Forward requires Accessibility access. Turn off blocking below to use Input Monitoring only."
                    : "SideVol only needs Input Monitoring to listen for mouse side buttons. No keyboard events are read."
            )
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button("Grant Access") {
                    if settings.consumeEvents {
                        monitor.requestAccessibilityPermission()
                    } else {
                        monitor.requestInputMonitoringPermission()
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button("Open Settings") {
                    if settings.consumeEvents {
                        monitor.openAccessibilitySettings()
                    } else {
                        monitor.openInputMonitoringSettings()
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.3), lineWidth: 1)
        )
    }

    private var volumeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(audio.outputDeviceName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                Text(audio.isMuted ? "Muted" : "\(Int((audio.volume * 100).rounded()))%")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                Button {
                    audio.toggleMute(showHUD: false)
                } label: {
                    Image(systemName: audio.menuBarSymbolName)
                        .font(.system(size: 13))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.borderless)
                .help(audio.isMuted ? "Unmute" : "Mute")

                Slider(
                    value: Binding(
                        get: { Double(audio.volume) },
                        set: { audio.setVolume(Float($0), showHUD: false) }
                    ),
                    in: 0...1
                )
            }
        }
        .padding(10)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var mappingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Button Mapping")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    settings.swapVolumeButtons()
                } label: {
                    Label("Swap", systemImage: "arrow.up.arrow.down")
                        .font(.system(size: 11))
                }
                .buttonStyle(.borderless)
                .help("Swap Volume Up and Volume Down buttons")
            }

            mappingRow(title: "Volume +", selection: $settings.volumeUpButton)
            mappingRow(title: "Volume −", selection: $settings.volumeDownButton)
            mappingRow(title: "Mute", selection: $settings.muteButton)

            if let last = monitor.lastDetectedButton {
                HStack(spacing: 4) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Text("Last pressed: \(MouseButtonOption.displayName(for: last))")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 2)
            }
        }
    }

    private func mappingRow(title: String, selection: Binding<Int>) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
            Spacer()
            Picker("", selection: selection) {
                ForEach(MouseButtonOption.allCases) { option in
                    Text(option.label).tag(option.rawValue)
                }
            }
            .labelsHidden()
            .frame(width: 175)
            .controlSize(.small)
        }
    }

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Step Size")
                    .font(.system(size: 12))
                Spacer()
                Text(String(format: "%.2g%%", settings.stepPercent))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            Slider(value: $settings.stepPercent, in: 2...15, step: 0.25)

            Toggle("Block browser Back / Forward (Accessibility)", isOn: $settings.consumeEvents)
                .font(.system(size: 12))
            Toggle("Hold button to repeat", isOn: $settings.holdToRepeat)
                .font(.system(size: 12))
            Toggle("Show on-screen volume HUD", isOn: $settings.showHUD)
                .font(.system(size: 12))

            if settings.isRunningInAppBundle {
                Toggle(
                    "Launch at login",
                    isOn: Binding(
                        get: { settings.launchAtLogin },
                        set: { settings.setLaunchAtLogin($0) }
                    )
                )
                .font(.system(size: 12))
            }
        }
    }

    private var footerSection: some View {
        HStack {
            Text("v1.0.0")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
            Spacer()
            Button("Quit SideVol") {
                monitor.stop()
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.borderless)
            .font(.system(size: 12))
            .keyboardShortcut("q")
        }
    }
}
