import AppKit
import SwiftUI

@MainActor
final class VolumeHUDController {
    static let shared = VolumeHUDController()

    private var panel: NSPanel?
    private var hideWorkItem: DispatchWorkItem?
    private let state = HUDState()

    private init() {}

    func show(volume: Float, isMuted: Bool) {
        state.volume = volume
        state.isMuted = isMuted

        let panel = ensurePanel()
        positionPanel(panel)

        hideWorkItem?.cancel()

        if !panel.isVisible {
            panel.alphaValue = 0
            panel.orderFrontRegardless()
        }

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.12
            panel.animator().alphaValue = 1.0
        }

        let workItem = DispatchWorkItem { [weak self] in
            self?.fadeOut()
        }
        hideWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1, execute: workItem)
    }

    private func fadeOut() {
        guard let panel else { return }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.25
            panel.animator().alphaValue = 0
        }, completionHandler: {
            panel.orderOut(nil)
        })
    }

    private func ensurePanel() -> NSPanel {
        if let panel { return panel }

        let size = NSSize(width: 230, height: 64)
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .statusBar
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        let hostingView = NSHostingView(rootView: VolumeHUDView(state: state))
        hostingView.frame = NSRect(origin: .zero, size: size)
        panel.contentView = hostingView

        self.panel = panel
        return panel
    }

    private func positionPanel(_ panel: NSPanel) {
        let mouseLocation = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) }) ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { return }

        let x = frame.midX - panel.frame.width / 2
        let y = frame.minY + 90
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }
}

@MainActor
final class HUDState: ObservableObject {
    @Published var volume: Float = 0.5
    @Published var isMuted: Bool = false
}

private struct VolumeHUDView: View {
    @ObservedObject var state: HUDState
    private let segments = 16

    private var iconName: String {
        if state.isMuted || state.volume <= 0.001 {
            return "speaker.slash.fill"
        } else if state.volume < 0.34 {
            return "speaker.wave.1.fill"
        } else if state.volume < 0.67 {
            return "speaker.wave.2.fill"
        } else {
            return "speaker.wave.3.fill"
        }
    }

    private var percentage: Int {
        state.isMuted ? 0 : Int((state.volume * 100).rounded())
    }

    private var filledSegments: Int {
        state.isMuted ? 0 : Int((state.volume * Float(segments)).rounded())
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconName)
                .font(.system(size: 19, weight: .semibold))
                .frame(width: 24)
                .foregroundStyle(state.isMuted ? .secondary : .primary)

            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(state.isMuted ? "Muted" : "Volume")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(percentage)%")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                }

                HStack(spacing: 2.5) {
                    ForEach(0..<segments, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(index < filledSegments ? Color.accentColor : Color.primary.opacity(0.15))
                            .frame(height: 6)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(width: 230, height: 64)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
        )
    }
}
