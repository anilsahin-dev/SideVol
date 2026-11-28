<p align="center">
  <img src="assets/banner.svg" alt="SideVol — macOS Mouse Side Button Volume Controller" width="100%" />
</p>

<p align="center">
  <a href="https://github.com/anilsahin-dev/SideVol/releases/latest">
    <img src="https://img.shields.io/github/v/release/anilsahin-dev/SideVol?style=flat-square&color=2563EB&label=Release" alt="Latest Release" />
  </a>
  <img src="https://img.shields.io/badge/macOS-13.0%2B-0F172A?style=flat-square&logo=apple&logoColor=white" alt="macOS 13.0+" />
  <img src="https://img.shields.io/badge/Swift-5.9%2B-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 5.9+" />
  <img src="https://img.shields.io/badge/Dependencies-Zero-10B981?style=flat-square" alt="Zero Dependencies" />
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-64748B?style=flat-square" alt="MIT License" />
  </a>
</p>

<p align="center">
  <strong>SideVol</strong> is a tiny, native macOS menu bar utility that turns your mouse's side buttons into instant <strong>Volume +</strong>, <strong>Volume −</strong>, and <strong>Mute</strong> controls — with zero third-party dependencies and minimal system permissions.
</p>

<p align="center">
  <img src="assets/preview.svg" alt="SideVol Menu Bar UI and Floating Volume HUD" width="100%" />
</p>

---

## Why SideVol?

| Feature | Details |
| :--- | :--- |
| **Instant Side-Button Volume** | Maps **Side Forward (Button 5)** → Volume + and **Side Back (Button 4)** → Volume − out of the box. |
| **Minimal Permissions** | Uses read-only **Input Monitoring** (`.listenOnly`) by default — no Accessibility permission required, and **no keyboard events are ever read**. |
| **Flexible Mapping & Swap** | One-click **Swap**, Middle Click / Buttons 6–8 support, optional **Mute** button, plus a live **Last pressed** button detector. |
| **Hold-to-Repeat** | Press and hold a side button to smoothly ramp system volume up or down. |
| **16-Segment Volume HUD** | Translucent, non-intrusive floating HUD on the active display (toggleable). |
| **Step Size Presets** | Quick presets (`3%`, `6.25%`, `10%`, `12.5%`) plus a fine-grained slider (`2%`–`15%`). |
| **Live CoreAudio Sync** | Stays synced with macOS keyboard volume keys and active output device changes (Speakers, AirPods, HDMI, USB DACs). |
| **Optional Back/Forward Blocking** | Opt-in toggle to consume side-button clicks so browsers/Finder don't navigate away (uses Accessibility when enabled). |
| **Native & Lightweight** | Pure SwiftUI + CoreAudio + CoreGraphics, `LSUIElement` menu bar app with native **Launch at Login** (`SMAppService`). |

---

## Install

### Option 1: Download Prebuilt App
1. Download `SideVol-macOS.zip` from the [**Latest Release**](https://github.com/anilsahin-dev/SideVol/releases/latest).
2. Unzip and drag **`SideVol.app`** into your **`/Applications`** folder.
3. Open **SideVol** from `/Applications`.

### Option 2: Build from Source

Requires macOS 13.0+ and Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/anilsahin-dev/SideVol.git
cd SideVol
chmod +x scripts/build-app.sh
./scripts/build-app.sh
cp -R dist/SideVol.app /Applications/
open /Applications/SideVol.app
```

---

## Permissions & Privacy

SideVol is built with **privacy first** — no network access, no analytics, no keyboard listeners, and no file access.

1. Click the **SideVol** icon in your menu bar.
2. Click **Open Settings** → macOS opens **System Settings → Privacy & Security → Input Monitoring**.
3. Toggle **SideVol** on. (If it isn't listed yet, click **Show App** in SideVol and drag `SideVol.app` into the Input Monitoring list.)
4. SideVol detects the permission automatically within 1–2 seconds — no restart needed.

<details>
<summary><strong>Troubleshooting: Permission toggle is on, but side buttons don't respond</strong></summary>

Because local/open-source builds are ad-hoc signed, macOS can occasionally cache an older app signature if you rebuild `SideVol.app`:

1. Open **System Settings → Privacy & Security → Input Monitoring**.
2. Select **SideVol**, click the **−** button to remove the stale entry.
3. Click **+** (or drag `/Applications/SideVol.app` into the list) and re-enable it.

</details>

<details>
<summary><strong>Optional: Blocking browser Back / Forward navigation</strong></summary>

By default, SideVol only requests **Input Monitoring** so it never asks for full Accessibility control. If you also want SideVol to *swallow* side-button clicks so browsers and Finder won't go Back/Forward, enable **"Block browser Back / Forward (Accessibility)"** in the popover and grant **Accessibility** permission when prompted.

</details>

---

## Architecture

```text
SideVol/
├── Package.swift               # SwiftPM manifest (macOS 13+, zero dependencies)
├── Resources/
│   └── Info.plist              # Menu-bar-only bundle metadata (LSUIElement)
├── Sources/SideVol/
│   ├── SideVolApp.swift        # MenuBarExtra entry point & dynamic status icon
│   ├── MenuBarView.swift       # SwiftUI popover UI & live button detector
│   ├── MouseEventMonitor.swift # CGEventTap (.listenOnly / .defaultTap) & repeat timer
│   ├── AudioController.swift   # CoreAudio volume/mute control & property listeners
│   ├── VolumeHUD.swift         # Floating 16-segment translucent HUD panel
│   └── SettingsStore.swift     # UserDefaults & SMAppService Launch at Login
└── scripts/
    ├── build-app.sh            # Builds release binary, icon, bundle & ad-hoc signature
    └── generate-icon.swift     # Programmatically renders AppIcon.icns
```

---

## License

MIT © 2026 SideVol Contributors — see [LICENSE](LICENSE).
