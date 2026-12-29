import AppKit
import SwiftUI

@main
struct SnowballGameApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            SnowballMenuActions(model: appDelegate.gameModel)
            Divider()
            Button("Quit Snowball Game") {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: [.command])
        } label: {
            SnowballMenuBarLabel(model: appDelegate.gameModel)
        }
    }
}

private struct SnowballMenuBarLabel: View {
    @ObservedObject var model: GameModel

    var body: some View {
        Image(systemName: model.isPaused ? "pause.circle" : "snowflake")
            .accessibilityLabel(model.isPaused ? "Snowball Game (Paused)" : "Snowball Game")
    }
}

private struct SnowballMenuActions: View {
    @ObservedObject var model: GameModel

    var body: some View {
        Button(model.isPaused ? "Resume Snowball Game" : "Pause Snowball Game") {
            model.togglePaused()
        }
        .keyboardShortcut("p", modifiers: [.command, .shift])

        Divider()

        Button(model.overlayLayerMode == .desktopScreen ? "Switch to Above Apps" : "Pin to Desktop Screen") {
            model.toggleOverlayLayerMode()
        }
        .keyboardShortcut("l", modifiers: [.command])

        Button(model.clickThrough ? "Disable Click-Through" : "Enable Click-Through") {
            model.toggleClickThrough()
        }
        .keyboardShortcut("p", modifiers: [.command])

        Divider()

        Button("Snow Giants Gallery") {
            model.showGallery = true
        }
        .keyboardShortcut("g", modifiers: [.command])

        Button(model.weatherMode == .blizzard ? "Calm Snowfall" : "Toggle Blizzard") {
            if model.isPaused { model.setPaused(false) }
            model.toggleBlizzard()
        }
        .keyboardShortcut("b", modifiers: [.command])

        Menu("Vehicle Skin") {
            ForEach(VehicleSkin.allCases) { skin in
                Button(model.vehicleSkin == skin ? "✓ \(skin.displayName)" : skin.displayName) {
                    model.setVehicleSkin(skin)
                }
            }
        }

        Button("Add Snow Burst") {
            if model.isPaused { model.setPaused(false) }
            model.dropSnowBurst()
        }
        .keyboardShortcut("s", modifiers: [.command, .shift])

        Button(model.autoDrive ? "✓ Auto-Scoop Vehicle" : "Auto-Scoop Vehicle") {
            model.toggleAutoDrive()
        }

        Divider()

        Button("Reset Score & Snow") {
            if model.isPaused { model.setPaused(false) }
            model.resetGame()
        }
        .keyboardShortcut("r", modifiers: [.command])
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let gameModel = GameModel()
    var windowController: FloatingWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let controller = FloatingWindowController(gameModel: gameModel)
        self.windowController = controller
        controller.showAndFocus()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationWillTerminate(_ notification: Notification) {
        gameModel.stopLoop()
        windowController?.teardown()
    }
}
