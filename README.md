# SideVol

A lightweight, native macOS menu bar app that maps your mouse side buttons to **Volume Up**, **Volume Down**, and **Mute**.

Built with SwiftUI, CoreGraphics (`CGEventTap`), and CoreAudio — zero third-party dependencies.

## Features

- **Side Button Volume Control**: Maps mouse Forward (Button 5) to **Volume +** and Back (Button 4) to **Volume −** out of the box.
- **Custom Button Mapping**: Swap Volume + / − in one click, assign Middle Click or extra mouse buttons (Buttons 6–8), or map a button to **Mute**.
- **Live Button Detector**: Press any extra mouse button and SideVol shows its exact macOS button number in the popover.
- **Block Browser Back / Forward**: Consumes mapped side-button clicks so browsers and Finder won't accidentally navigate away (toggleable).
- **Hold-to-Repeat**: Hold down a side button to smoothly ramp volume up or down.
- **On-Screen Volume HUD**: Translucent, macOS-style floating volume indicator on the active display (toggleable).
- **Customizable Step Size**: Adjust volume increments from `2%` to `15%` (defaults to `6.25%`, matching macOS's native 16-step volume).
- **Live Sync with macOS Audio**: Uses CoreAudio property listeners to stay in sync with keyboard volume keys and output device changes (Speakers, AirPods, HDMI, etc.).
- **Launch at Login**: Native `SMAppService` integration when run as `SideVol.app`.

## Requirements

- macOS 13.0 (Ventura) or later
- Swift 5.9+ (Xcode Command Line Tools)
- A mouse with extra / side buttons

## Build & Run

```bash
git clone https://github.com/anilsahin-dev/SideVol.git
cd SideVol
chmod +x scripts/build-app.sh
./scripts/build-app.sh
open dist/SideVol.app
```

To install it in your Applications folder:

```bash
cp -R dist/SideVol.app /Applications/
open /Applications/SideVol.app
```

You can also run directly with Swift Package Manager during development:

```bash
swift run
```

## Permissions

SideVol is designed to request the **minimum possible permissions**:

- **Default mode (Input Monitoring only):** Uses a read-only `CGEventTap (.listenOnly)` filtered strictly to extra mouse buttons (`otherMouseDown` / `otherMouseUp`). No keyboard events are listened to, and **Accessibility permission is not required**.
  1. Click the **SideVol** icon in your menu bar.
  2. Click **Grant Access** (or **Open Settings** → *Privacy & Security → Input Monitoring*).
  3. Enable the toggle next to **SideVol**.
- **Optional — Block browser Back / Forward:** If you enable *"Block browser Back / Forward"* in the menu bar popover, macOS requires **Accessibility** permission so SideVol can consume side-button events before they reach browsers or Finder.

SideVol automatically detects permission changes within 1–2 seconds — no restart required.

## Project Structure

```text
SideVol/
├── Package.swift
├── Resources/
│   └── Info.plist
├── Sources/SideVol/
│   ├── SideVolApp.swift        # MenuBarExtra entry point & AppDelegate
│   ├── MenuBarView.swift       # SwiftUI menu bar popover UI
│   ├── MouseEventMonitor.swift # Global CGEventTap & hold-to-repeat handler
│   ├── AudioController.swift   # CoreAudio volume/mute control & listeners
│   ├── VolumeHUD.swift         # Translucent floating volume HUD panel
│   └── SettingsStore.swift     # UserDefaults & Launch at Login persistence
└── scripts/
    ├── build-app.sh            # Builds, bundles, and ad-hoc signs SideVol.app
    └── generate-icon.swift     # Generates AppIcon.icns programmatically
```

## License

MIT — see [LICENSE](LICENSE) for details.
