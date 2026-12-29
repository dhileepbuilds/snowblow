# Snowball Game (macOS SwiftUI + AppKit)

A compact, offline-only macOS 26+ snowball screen game that renders transparently directly on your Mac desktop screen (above your wallpaper & desktop icons, spanning the full width of the top edge of the Dock).

## Build & Run on macOS

Requires **macOS 26.0+** with Xcode / Swift 6 command line tools installed.

```bash
cd snowball-game
swift build -c release
swift test
./build_app.sh
open dist/SnowballGame.app
```

When launched, the app prints its computed screen metrics (`screen.frame`, `visibleFrame`, `dockInset`, `mode`, `clickThrough`, and `level`) to stdout so you can verify exact alignment above the Dock.

## Controls & Menu Bar Extra

A **snowflake icon** appears in the macOS menu bar with 1-click controls (works even when Click-Through is active or pinned to the desktop screen):

- **Layer Mode (`L` / `Cmd+L`)**: Switches between **Desktop Screen** (default — sits directly on your Mac desktop behind regular apps with no floating window) and **Above Apps** (floats transparently over open apps).
- **Click-Through (`P` / `Cmd+P`)**: Lets clicks pass straight through the snow to Finder, desktop icons, and apps underneath.
- **Drag / Click**: Pull back and release to throw a snowball along the dotted wind-adjusted arc.
- **Arrow Keys (`←/→` or `A/D`)**: Drive the snowcat vehicle across the full Dock edge.
- **Up / Down (`↑/↓` or `W/S`)**: Adjust launch angle; **Space / Return** throws.
- **Vehicle Skin (`V`)**: Cycles Alpine Rescue, Arctic Patrol, Forest Ranger, and Midnight Stealth.
- **Blizzard (`B` / `Cmd+B`)**: Toggles dynamic snowfall and sweeping crosswind.
- **Snow Giants Gallery (`G` / `Cmd+G`)**: Opens a floating gallery window with stats, badges, and local `UserDefaults` history.
- **Reset (`R` / `Cmd+R`)**: Resets score and lays fresh snow across the full Dock.
