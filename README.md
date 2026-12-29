<div align="center">

  <img src="./assets/snowball-logo.jpg" alt="Snowball Game logo" width="132" />

  <h1>Snowball Game</h1>

  <p><strong>A cozy, transparent macOS desktop game that sweeps falling snow across your Dock and builds Snow Giants little by little.</strong></p>

  <p>
    <img alt="Platform: macOS 26+" src="https://img.shields.io/badge/macOS-26%2B-0b1326?style=flat-square&logo=apple&logoColor=white" />
    <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-f05138?style=flat-square&logo=swift&logoColor=white" />
    <img alt="Offline Only" src="https://img.shields.io/badge/Privacy-100%25%20Offline-0f766e?style=flat-square" />
    <img alt="Zero Dependencies" src="https://img.shields.io/badge/Dependencies-None-2563eb?style=flat-square" />
  </p>

  <p>
    <a href="#download"><strong>Download</strong></a> ·
    <a href="#highlights">Highlights</a> ·
    <a href="#controls">Controls</a> ·
    <a href="#build-from-source">Build from Source</a> ·
    <a href="#privacy--permissions">Privacy</a>
  </p>

</div>

<p align="center">
  <img src="./assets/snowball-banner.jpg" alt="Snowball Game running along the top edge of a macOS Dock, with an alpine snowcat building a three-tier Snow Giant" width="100%" />
</p>

---

## Download

| Release | Format | Requirements |
| --- | --- | --- |
| **Latest macOS Build** | [`SnowballGame-macOS.zip`](../../releases/latest) *(replace with your GitHub Release once published)* | macOS 26.0+ (Apple Silicon or Intel) |

### Quick Install
1. Download **`SnowballGame-macOS.zip`** from the [Releases](../../releases) page.
2. Unzip and drag **`SnowballGame.app`** into `/Applications`.
3. Open **SnowballGame** — if macOS shows an unsigned-app prompt on first launch, right-click the app and choose **Open**.

> **Hosting a Release?** Run `./snowball-game/build_app.sh` on your Mac. It automatically compiles the Swift 6 release binary, embeds `AppIcon.icns`, ad-hoc signs the bundle, and outputs `snowball-game/dist/SnowballGame-macOS.zip` ready to attach to a GitHub Release.

---

## Highlights

- **Direct Desktop Screen Overlay** — Transparent borderless rendering pinned right onto your real Mac desktop (behind regular apps by default, with a 1-click **Above Apps** mode and **Click-Through** toggle).
- **Measured Dock Alignment** — Automatically measures your actual macOS Dock width via Accessibility (`AXList`), Dock window bounds, or `com.apple.dock` icon sizing preferences and refreshes every 2 seconds. Snow drifts and the snowcat vehicle stay neatly framed to your Dock's edges.
- **Incremental Snow Giant Builder** — Watch the snowcat scoop falling flakes across the Dock and toss tiny loads onto the right edge to grow 3-tier Snow Giants (*Base → Torso → Head*), complete with top hats, scarves, coal buttons, and flanking display spots.
- **4 Vehicle Skins** — Switch between *Alpine Rescue*, *Arctic Patrol*, *Forest Ranger*, and *Midnight Stealth* (`V`), persisted locally.
- **Dynamic Snowfall & Blizzard** — Toggle between *Calm Snow*, *Flurry*, and *Blizzard* (`B`) with sweeping crosswind ribbons, diagonal streaks, and wind-curved snowball arcs.
- **Snow Giants Gallery** — Dedicated floating gallery window (`G`) tracking completed giants, build times, scoops delivered, heights, and 6 milestone badges.

---

## Controls

A **snowflake icon** stays in your macOS menu bar so every control remains reachable even in Click-Through or Desktop Screen mode.

| Action | Shortcut |
| --- | --- |
| Throw snowball / aim arc | **Click** or **Drag** |
| Drive snowcat along Dock | **← / →** or **A / D** |
| Adjust launch angle & throw | **↑ / ↓** (`W / S`) + **Space / Return** |
| Open Snow Giants Gallery | **G** (`⌘G`) |
| Toggle Blizzard | **B** (`⌘B`) |
| Cycle Vehicle Skin | **V** |
| Switch Desktop Screen / Above Apps | **L** (`⌘L`) |
| Toggle Click-Through | **P** (`⌘P`) |
| Reset snow & score | **R** (`⌘R`) |

---

## Build from Source

Requires **macOS 26.0+** and Xcode / Swift 6 command line tools.

```bash
git clone https://github.com/<your-username>/<your-repo>.git
cd <your-repo>/snowball-game
swift build -c release
swift test
./build_app.sh
open dist/SnowballGame.app
```

When launched, the app prints its computed screen and Dock measurements (`screen.frame`, `visibleFrame`, `dockInset`, `dockSpan`, source `ax`/`window`/`defaults`, `mode`, `clickThrough`, and `level`) to stdout so you can confirm exact Dock alignment.

---

## Privacy & Permissions

- **100% Offline:** Zero network calls, zero analytics, zero telemetry, zero external dependencies.
- **Local Storage Only:** Completed Snow Giants, selected vehicle skin, and layer preference are saved locally via `UserDefaults`.
- **Optional Accessibility Access:** Never required. If granted in *System Settings → Privacy & Security → Accessibility*, the app uses `AXList` for pixel-exact Dock width measurement; otherwise it falls back automatically to Dock window bounds and `com.apple.dock` preferences.

---

<p align="center">
  Built with Swift 6, SwiftUI, and AppKit for macOS 26+.
</p>
