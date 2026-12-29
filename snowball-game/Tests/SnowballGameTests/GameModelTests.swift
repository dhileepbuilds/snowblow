import AppKit
import XCTest
@testable import SnowballGame

final class GameModelTests: XCTestCase {
    @MainActor
    func testSnowAndVehicleStayWithinMeasuredDockBounds() {
        let model = GameModel(autoStartTimer: false)
        model.updateCanvasSize(CGSize(width: 1512, height: 900))
        model.updateDockBounds(left: 466, right: 1046)
        XCTAssertEqual(model.dockLeft, 466)
        XCTAssertEqual(model.dockRight, 1046)
        XCTAssertEqual(model.dockSpanWidth, 580)
        XCTAssertGreaterThanOrEqual(model.vehicleX, model.vehicleMinX)
        XCTAssertLessThanOrEqual(model.vehicleX, model.vehicleMaxX)
        XCTAssertLessThanOrEqual(model.giantBuildX, model.dockRight)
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
    func testPauseFreezesSimulationUntilResumed() {
        let model = GameModel(autoStartTimer: false)
        model.updateCanvasSize(CGSize(width: 1280, height: 720))
        model.updateDockBounds(left: 340, right: 940)
        let savedX = model.vehicleX
        let savedSeconds = model.currentBuildSeconds

        model.setPaused(true)
        XCTAssertTrue(model.isPaused)
        for _ in 0..<60 {
            model.step(dt: 1.0 / 60.0)
        }
        XCTAssertEqual(model.vehicleX, savedX)
        XCTAssertEqual(model.currentBuildSeconds, savedSeconds)

        model.setPaused(false)
        XCTAssertFalse(model.isPaused)
        model.step(dt: 1.0 / 60.0)
        XCTAssertGreaterThan(model.currentBuildSeconds, savedSeconds)
    }

    @MainActor
    func testVehicleScoopsAndBuildsSnowGiantIncrementally() {
        let model = GameModel(autoStartTimer: false)
        model.updateCanvasSize(CGSize(width: 1280, height: 720))
        model.updateDockBounds(left: 340, right: 940)
        let initialProgress = model.giantProgress
        var minSeenX = model.vehicleX
        var maxSeenX = model.vehicleX

        for _ in 0..<420 {
            model.step(dt: 1.0 / 60.0)
            minSeenX = min(minSeenX, model.vehicleX)
            maxSeenX = max(maxSeenX, model.vehicleX)
        }

        XCTAssertLessThanOrEqual(minSeenX, model.vehicleMinX + 8)
        XCTAssertGreaterThanOrEqual(maxSeenX, model.vehicleMaxX - 8)
        XCTAssertTrue(
            model.giantProgress > initialProgress || model.giantsBuilt > 0,
            "Vehicle should sweep end-to-end across the Dock and deliver loads to grow the Snow Giant."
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
