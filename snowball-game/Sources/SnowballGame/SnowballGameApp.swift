import AppKit
import SwiftUI

@main
struct SnowballGameApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
        .commands {
            CommandMenu("Game") {
                SnowballMenuActions(model: appDelegate.gameModel)
            }
        }

        MenuBarExtra("Snowball Game", systemImage: "snowflake") {
            SnowballMenuActions(model: appDelegate.gameModel)
            Divider()
            Button("Quit Snowball Game") {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: [.command])
        }
    }
}

private struct SnowballMenuActions: View {
    @ObservedObject var model: GameModel

    var body: some View {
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
            model.dropSnowBurst()
        }
        .keyboardShortcut("s", modifiers: [.command, .shift])

        Button(model.autoDrive ? "✓ Auto-Scoop Vehicle" : "Auto-Scoop Vehicle") {
            model.toggleAutoDrive()
        }

        Divider()

        Button("Reset Score & Snow") {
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
        NSApp.setActivationPolicy(.regular)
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
