<div align="center">

  <img src="./assets/snowball-logo.jpg" alt="Snowball Game logo" width="120" />

  <h1>Snowball Game (macOS)</h1>

  <p>A compact, offline-only macOS 26+ desktop screen game framed strictly to your real Dock length.</p>

  <p>
    <img alt="Platform: macOS 26+" src="https://img.shields.io/badge/macOS-26%2B-0b1326?style=flat-square&logo=apple&logoColor=white" />
    <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-f05138?style=flat-square&logo=swift&logoColor=white" />
    <img alt="Offline Only" src="https://img.shields.io/badge/Privacy-100%25%20Offline-0f766e?style=flat-square" />
  </p>

</div>

<p align="center">
  <img src="./assets/snowball-banner.jpg" alt="Snowball Game showcase running on top of a macOS Dock" width="100%" />
</p>

## Build, Package & Run on macOS

Requires **macOS 26.0+** with Xcode / Swift 6 command line tools installed.

```bash
cd snowball-game
swift build -c release
swift test
./build_app.sh
open dist/SnowballGame.app
```

Running `./build_app.sh` (or `./build_app.sh 1.0.1`) builds:
- `dist/SnowballGame.app` (with `AppIcon.icns` generated from `assets/snowball-logo.jpg` and stamped SemVer)
- `dist/SnowballGame-<version>.dmg` (drag-to-Applications disk image)
- `dist/SnowballGame-<version>.pkg` (standard macOS installer package)

When launched, the app prints its computed screen and Dock metrics (`screen.frame`, `visibleFrame`, `dockInset`, `dockSpan`, measurement source `ax` / `window` / `defaults`, `mode`, `clickThrough`, and `level`) to stdout so you can verify exact alignment with your Dock.

## Controls & Menu Bar Extra

A **snowflake icon** appears in the macOS menu bar with 1-click controls (works even when Click-Through is active or pinned to the desktop screen):

| Action | Shortcut |
| --- | --- |
| Pause / Resume overlay | **⌘⇧P** (or **Pause** button) |
| Layer Mode (**Desktop Screen** / **Above Apps**) | **L** (`⌘L`) |
| Click-Through desktop | **P** (`⌘P`) |
| Snow Giants Gallery | **G** (`⌘G`) |
| Toggle Blizzard | **B** (`⌘B`) |
| Cycle Vehicle Skin (4 skins) | **V** |
| Throw snowball / aim arc | **Click** or **Drag** |
| Drive snowcat along measured Dock | **← / →** or **A / D** |
| Adjust launch angle & throw | **↑ / ↓** (`W / S`) + **Space / Return** |
| Reset score & snow | **R** (`⌘R`) |
