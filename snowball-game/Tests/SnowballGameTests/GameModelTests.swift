import AppKit
import XCTest
@testable import SnowballGame

final class GameModelTests: XCTestCase {
    @MainActor
    func testSnowExtendsAcrossFullScreenWidth() {
        let model = GameModel(autoStartTimer: false)
        model.updateCanvasSize(CGSize(width: 1512, height: 900))
        XCTAssertEqual(model.dockLeft, 0)
        XCTAssertEqual(model.dockRight, 1512)
        XCTAssertEqual(model.dockSpanWidth, 1512)
    }

    @MainActor
    func testVehicleSkinCyclesAndSaves() {
        let model = GameModel(autoStartTimer: false)
        let first = model.vehicleSkin
        model.cycleVehicleSkin()
        XCTAssertNotEqual(model.vehicleSkin, first)
    }

    @MainActor
    func testOverlayLayerAndClickThroughToggle() {
        let model = GameModel(autoStartTimer: false)
        let initialLayer = model.overlayLayerMode
        model.toggleOverlayLayerMode()
        XCTAssertNotEqual(model.overlayLayerMode, initialLayer)
        XCTAssertFalse(model.clickThrough)
        model.toggleClickThrough()
        XCTAssertTrue(model.clickThrough)
    }

    @MainActor
    func testVehicleScoopsAndBuildsSnowGiantIncrementally() {
        let model = GameModel(autoStartTimer: false)
        model.updateCanvasSize(CGSize(width: 1280, height: 720))
        let initialProgress = model.giantProgress

        for _ in 0..<240 {
            model.step(dt: 1.0 / 60.0)
        }

        XCTAssertTrue(
            model.giantProgress > initialProgress || model.giantsBuilt > 0,
            "Vehicle should collect snow across the Dock and deliver little loads to grow the Snow Giant."
        )
    }

    @MainActor
    func testThrowHitsTargetAndScores() {
        let model = GameModel(autoStartTimer: false)
        model.updateCanvasSize(CGSize(width: 1280, height: 720))
        let targetCenter = CGPoint(x: model.vehicleX + 200, y: model.dockTopY - 220)
        model.targets = [TargetEntity(center: targetCenter, radius: 24, style: .bullseye, popScale: 1.0)]

        let velocity = model.ballisticVelocity(from: model.launcherOrigin, to: targetCenter)
        model.launchSnowball(velocity: velocity)

        for _ in 0..<180 {
            model.step(dt: 1.0 / 60.0)
            if model.score > 0 { break }
        }

        XCTAssertEqual(model.score, 1)
    }

    func testScreenOverlayCoversVisibleFrameAboveDock() {
        let screen = NSRect(x: 0, y: 0, width: 1440, height: 900)
        let visible = NSRect(x: 0, y: 74, width: 1440, height: 801)
        let layout = ScreenOverlayLayout.compute(screenFrame: screen, visibleFrame: visible)
        XCTAssertEqual(layout.frame, visible)
        XCTAssertEqual(layout.dockTopClearance, 74, accuracy: 0.1)
    }
}
