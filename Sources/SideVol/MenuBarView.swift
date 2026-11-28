import SwiftUI

struct MenuBarView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var audio: AudioController
    @ObservedObject var monitor: MouseEventMonitor

    private let stepPresets: [Double] = [3.0, 6.25, 10.0, 12.5]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection

            if !monitor.hasRequiredPermission {
                permissionBanner
            }

            volumeCard

            mappingCard

            preferencesCard

            footerSection
        }
        .padding(14)
        .frame(width: 324)
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: settings.isEnabled && monitor.isTapActive
                                ? [Color.accentColor, Color.accentColor.opacity(0.7)]
                                : [Color.secondary.opacity(0.25), Color.secondary.opacity(0.15)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 34, height: 34)
                Image(systemName: "computermouse.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(settings.isEnabled && monitor.isTapActive ? .white : .secondary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("SideVol")
                    .font(.system(size: 14, weight: .semibold))
                HStack(spacing: 5) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 6.5, height: 6.5)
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
        return monitor.isTapActive ? "Listening to mouse" : "Starting..."
    }

    // MARK: - Permission Banner

    private var permissionBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(.orange)
                Text(settings.consumeEvents ? "Accessibility Permission Needed" : "Input Monitoring Permission Needed")
                    .font(.system(size: 12, weight: .semibold))
            }

            Text(
                settings.consumeEvents
                    ? "Enable SideVol in Privacy & Security → Accessibility to block browser Back/Forward."
                    : "Enable SideVol in Privacy & Security → Input Monitoring to use mouse side buttons. No keyboard input is read."
            )
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button {
                    if settings.consumeEvents {
                        monitor.requestAccessibilityPermission()
                    } else {
                        monitor.requestInputMonitoringPermission()
                    }
                } label: {
                    Label("Open Settings", systemImage: "gearshape.fill")
                        .font(.system(size: 11.5, weight: .medium))
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button {
                    monitor.revealAppInFinder()
                } label: {
                    Text("Show App")
                        .font(.system(size: 11.5))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Reveal SideVol.app in Finder if you need to drag it into the list")

                Spacer()

                Button {
                    monitor.refreshPermissionAndStart()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11.5))
                }
                .buttonStyle(.borderless)
                .help("Re-check permission status")
            }
        }
        .padding(11)
        .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.32), lineWidth: 1)
        )
    }

    // MARK: - Volume Card

    private var volumeCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Image(systemName: "hifispeaker.fill")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                Text(audio.outputDeviceName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                Text(audio.isMuted ? "Muted" : "\(Int((audio.volume * 100).rounded()))%")
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(audio.isMuted ? .orange : .primary)
            }

            HStack(spacing: 8) {
                Button {
                    audio.toggleMute(showHUD: settings.showHUD)
                } label: {
                    Image(systemName: audio.menuBarSymbolName)
                        .font(.system(size: 13))
                        .frame(width: 24, height: 24)
                        .background(Color.primary.opacity(0.07), in: Circle())
                }
                .buttonStyle(.plain)
                .help(audio.isMuted ? "Unmute" : "Mute")

                Slider(
                    value: Binding(
                        get: { Double(audio.volume) },
                        set: { audio.setVolume(Float($0), showHUD: false) }
                    ),
                    in: 0...1
                )

                HStack(spacing: 4) {
                    Button {
                        audio.adjustVolume(by: -Float(settings.stepPercent / 100.0), showHUD: settings.showHUD)
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 10, weight: .bold))
                            .frame(width: 20, height: 20)
                            .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .help("Decrease volume")

                    Button {
                        audio.adjustVolume(by: Float(settings.stepPercent / 100.0), showHUD: settings.showHUD)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                            .frame(width: 20, height: 20)
                            .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .help("Increase volume")
                }
            }
        }
        .padding(11)
        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
        )
    }

    // MARK: - Button Mapping Card

    private var mappingCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("BUTTON MAPPING")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    settings.swapVolumeButtons()
                } label: {
                    Label("Swap", systemImage: "arrow.up.arrow.down")
                        .font(.system(size: 10.5, weight: .medium))
                }
                .buttonStyle(.borderless)
                .help("Swap Volume + and Volume − buttons")
            }

            mappingRow(icon: "speaker.plus.fill", title: "Volume +", selection: $settings.volumeUpButton)
            mappingRow(icon: "speaker.minus.fill", title: "Volume −", selection: $settings.volumeDownButton)
            mappingRow(icon: "speaker.slash.fill", title: "Mute", selection: $settings.muteButton)

            if let last = monitor.lastDetectedButton {
                HStack(spacing: 5) {
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 5, height: 5)
                    Text("Last pressed: \(MouseButtonOption.displayName(for: last))")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 2)
            }
        }
        .padding(11)
        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
        )
    }

    private func mappingRow(icon: String, title: String, selection: Binding<Int>) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: 16)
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

    // MARK: - Preferences Card

    private var preferencesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Step Size")
                    .font(.system(size: 12))
                Spacer()
                HStack(spacing: 4) {
                    ForEach(stepPresets, id: \.self) { preset in
                        let isSelected = abs(settings.stepPercent - preset) < 0.01
                        Button(String(format: "%.2g%%", preset)) {
                            settings.stepPercent = preset
                        }
                        .font(.system(size: 10, weight: isSelected ? .semibold : .regular, design: .rounded))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2.5)
                        .background(
                            isSelected ? Color.accentColor : Color.primary.opacity(0.07),
                            in: Capsule()
                        )
                        .foregroundStyle(isSelected ? .white : .primary)
                        .buttonStyle(.plain)
                    }
                }
            }

            Slider(value: $settings.stepPercent, in: 2...15, step: 0.25)

            Divider()
                .padding(.vertical, 1)

            Toggle("Hold button to repeat", isOn: $settings.holdToRepeat)
                .font(.system(size: 12))
            Toggle("Show on-screen volume HUD", isOn: $settings.showHUD)
                .font(.system(size: 12))
            Toggle("Block browser Back / Forward (Accessibility)", isOn: $settings.consumeEvents)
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
        .padding(11)
        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
        )
    }

    // MARK: - Footer

    private var footerSection: some View {
        HStack {
            Text("SideVol v1.0.0")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
            Spacer()
            Button("Quit") {
                monitor.stop()
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.borderless)
            .font(.system(size: 12, weight: .medium))
            .keyboardShortcut("q")
        }
        .padding(.horizontal, 2)
    }
}
