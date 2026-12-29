import Foundation
import CoreGraphics
import SwiftUI

enum VehicleTask: Sendable {
    case scooping
    case delivering
    case depositing
}

enum OverlayLayerMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case desktopScreen
    case floatingOverlay

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .desktopScreen: return "Desktop Screen"
        case .floatingOverlay: return "Above Apps"
        }
    }
}

enum WeatherMode: CaseIterable, Sendable {
    case calm
    case flurry
    case blizzard

    var label: String {
        switch self {
        case .calm: return "Calm Snow"
        case .flurry: return "Flurry"
        case .blizzard: return "Blizzard"
        }
    }
}

enum VehicleSkin: String, CaseIterable, Identifiable, Codable, Sendable {
    case alpineRescue
    case arcticPatrol
    case forestRanger
    case midnightStealth

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .alpineRescue: return "Alpine Rescue"
        case .arcticPatrol: return "Arctic Patrol"
        case .forestRanger: return "Forest Ranger"
        case .midnightStealth: return "Midnight Stealth"
        }
    }

    var bodyColor: Color {
        switch self {
        case .alpineRescue: return Color(red: 0.88, green: 0.33, blue: 0.20)
        case .arcticPatrol: return Color(red: 0.16, green: 0.56, blue: 0.86)
        case .forestRanger: return Color(red: 0.16, green: 0.56, blue: 0.38)
        case .midnightStealth: return Color(red: 0.24, green: 0.28, blue: 0.36)
        }
    }

    var cabColor: Color {
        switch self {
        case .alpineRescue: return Color(red: 0.82, green: 0.26, blue: 0.14)
        case .arcticPatrol: return Color(red: 0.11, green: 0.45, blue: 0.74)
        case .forestRanger: return Color(red: 0.11, green: 0.44, blue: 0.29)
        case .midnightStealth: return Color(red: 0.16, green: 0.19, blue: 0.25)
        }
    }

    var stripeColor: Color {
        switch self {
        case .alpineRescue: return .white.opacity(0.92)
        case .arcticPatrol: return Color(red: 0.82, green: 0.96, blue: 1.0)
        case .forestRanger: return Color(red: 0.98, green: 0.84, blue: 0.34)
        case .midnightStealth: return Color(red: 0.38, green: 0.76, blue: 1.0)
        }
    }

    var windshieldColor: Color {
        switch self {
        case .alpineRescue: return Color(red: 0.73, green: 0.90, blue: 0.99)
        case .arcticPatrol: return Color(red: 0.85, green: 0.97, blue: 1.0)
        case .forestRanger: return Color(red: 0.80, green: 0.95, blue: 0.90)
        case .midnightStealth: return Color(red: 0.54, green: 0.78, blue: 0.96)
        }
    }

    var beaconColor: Color {
        switch self {
        case .alpineRescue: return Color(red: 0.96, green: 0.62, blue: 0.04)
        case .arcticPatrol: return Color(red: 0.22, green: 0.74, blue: 0.97)
        case .forestRanger: return Color(red: 0.98, green: 0.75, blue: 0.14)
        case .midnightStealth: return Color(red: 0.96, green: 0.58, blue: 0.24)
        }
    }
}

struct WindRibbon: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var len: CGFloat
    var speed: CGFloat
    var alpha: Double
}

struct DeliveryClod: Identifiable {
    let id = UUID()
    var position: CGPoint
    var start: CGPoint
    var target: CGPoint
    var t: CGFloat = 0
    let duration: CGFloat = 0.34
    let radius: CGFloat
    let amount: CGFloat
}

struct CompletedGiant: Identifiable {
    let id: UUID
    let isLeftSide: Bool
    let slotIndex: Int
    let scale: CGFloat
    let styleIndex: Int
    var hopProgress: CGFloat = 0
    var swayPhase: CGFloat = 0
}

struct SnowGiantRecord: Identifiable, Codable, Sendable {
    let id: UUID
    let number: Int
    let name: String
    let completedAt: Date
    let buildTimeSeconds: Int
    let scoopsDelivered: Int
    let hitsDuringBuild: Int
    let heightMeters: Double
    let scale: Double
    let styleIndex: Int
    let badgeTitle: String
}

struct SnowballProjectile: Identifiable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGVector
    var bounces: Int = 0
    var trail: [CGPoint] = []
}

struct SnowParticle: Identifiable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGPoint
    var radius: CGFloat
    var alpha: Double
    var life: Double
    var maxLife: Double
    var isAccent: Bool
}

struct MuzzleFlash: Identifiable {
    let id = UUID()
    var position: CGPoint
    var angle: CGFloat
    var life: Double = 0
    let maxLife: Double = 0.26
}

struct FloatingScorePopup: Identifiable {
    let id = UUID()
    var position: CGPoint
    var text: String
    var alpha: Double
    var life: Double
    let maxLife: Double = 0.9
}

struct FallingFlake: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var radius: CGFloat
    var opacity: Double
    var snowAmount: CGFloat
}

enum TargetStyle: CaseIterable, Sendable {
    case snowman
    case bullseye
    case pineOrnament
}

struct TargetEntity: Identifiable {
    let id = UUID()
    var center: CGPoint
    var radius: CGFloat = 24
    var style: TargetStyle
    var isHit: Bool = false
    var popScale: CGFloat = 0.25
    var bobPhase: CGFloat = 0
}

@MainActor
final class GameModel: ObservableObject {
    static let gravity: CGFloat = 640.0
    static let snowballRadius: CGFloat = 9.5
    static let maxLaunchSpeed: CGFloat = 1120.0
    static let slingshotPowerScale: CGFloat = 4.9
    static let bounceRestitution: CGFloat = 0.44
    static let bounceFriction: CGFloat = 0.68
    static let maxPackedSnowballs = 6
    static let driftBinsCount = 36 // Spans strictly the measured Dock length
    static let maxDriftHeight: CGFloat = 22.0
    static let vehicleWidth: CGFloat = 88.0
    static let vehicleSpeed: CGFloat = 175.0
    static let turretBarrelLength: CGFloat = 22.0

    private static let galleryDefaultsKey = "snowball_giant_gallery_v1"
    private static let skinDefaultsKey = "snowball_vehicle_skin_v1"
    private static let layerDefaultsKey = "snowball_overlay_layer_v1"

    private static let giantNames = [
        "Frosty Peak", "Drift Baron", "Powder Gus", "Glacier Mae", "Summit Otto",
        "Flurry Kit", "Alpine Pip", "Timber Flake", "Crystal Ben", "Bramble Ice"
    ]

    @Published var canvasSize: CGSize = CGSize(width: 1280, height: 720)
    @Published var dockLeft: CGFloat = 320
    @Published var dockRight: CGFloat = 960
    @Published var driftBins: [CGFloat] = []
    @Published var vehicleX: CGFloat = 640
    @Published var vehicleFacing: CGFloat = 1
    @Published var wheelAngle: CGFloat = 0
    @Published var vehicleTask: VehicleTask = .scooping
    @Published var vehicleSkin: VehicleSkin = .alpineRescue
    @Published var overlayLayerMode: OverlayLayerMode = .desktopScreen
    @Published var clickThrough: Bool = false
    @Published var isPaused: Bool = false
    @Published var carrySnow: CGFloat = 0
    @Published var scoopProgress: CGFloat = 0.35
    @Published var packedSnowballs: Int = 3
    @Published var autoDrive: Bool = true
    @Published var weatherMode: WeatherMode = .calm
    @Published var currentWind: CGFloat = 0
    @Published var windRibbons: [WindRibbon] = []

    @Published var giantProgress: CGFloat = 0.14
    @Published var giantsBuilt: Int = 0
    @Published var activeGiantPulse: CGFloat = 0
    @Published var currentScoops: Int = 0
    @Published var currentHits: Int = 0
    @Published var currentBuildSeconds: TimeInterval = 0
    @Published var giantHistory: [SnowGiantRecord] = []
    @Published var completedGiants: [CompletedGiant] = []
    @Published var deliveryClods: [DeliveryClod] = []
    @Published var showGallery: Bool = false

    @Published var projectiles: [SnowballProjectile] = []
    @Published var targets: [TargetEntity] = []
    @Published var particles: [SnowParticle] = []
    @Published var muzzleFlashes: [MuzzleFlash] = []
    @Published var popups: [FloatingScorePopup] = []
    @Published var flakes: [FallingFlake] = []
    @Published var turretRecoil: CGFloat = 0
    @Published var vehicleBounce: CGFloat = 0
    @Published var lastAimAngle: CGFloat? = nil

    @Published var isDragging: Bool = false
    @Published var dragStart: CGPoint = .zero
    @Published var dragCurrent: CGPoint = .zero
    @Published var keyboardAimAngle: CGFloat = .pi / 3.3
    @Published var keyboardPower: CGFloat = 740
    @Published var showKeyboardPreview: Bool = false

    @Published var score: Int = 0
    @Published var throwsCount: Int = 0
    @Published var hitsCount: Int = 0
    @Published var streak: Int = 0
    @Published var bestStreak: Int = 0
    @Published var lastEventText: String = "Vehicle and snow framed to the measured Dock length"

    private var vehicleVx: CGFloat = 0
    private var moveInput: CGFloat = 0
    private var depositCooldown: TimeInterval = 0
    private var windPhase: CGFloat = 0
    private let autoStartTimer: Bool
    private var timer: Timer?
    private var lastTick: TimeInterval = 0

    var dockSpanWidth: CGFloat { max(120, dockRight - dockLeft) }
    var dockTopY: CGFloat { canvasSize.height }

    // Snow Giant build pad sits at the right end of the measured Dock edge
    var giantBuildX: CGFloat {
        max(dockLeft + 96, dockRight - 38)
    }

    var giantStageLabel: String {
        if giantProgress < 0.42 { return "Base" }
        if giantProgress < 0.74 { return "Torso" }
        return "Head"
    }

    var vehicleMinX: CGFloat { dockLeft + Self.vehicleWidth / 2 - 4 }
    var vehicleMaxX: CGFloat { max(vehicleMinX, giantBuildX - 68) }

    var turretPivot: CGPoint {
        CGPoint(
            x: vehicleX + vehicleFacing * 10,
            y: dockTopY - 37 + vehicleBounce * 3.0
        )
    }

    var effectiveAimAngle: CGFloat {
        if let vel = currentAimVelocity(), hypot(vel.dx, vel.dy) > 1 {
            return atan2(vel.dy, vel.dx)
        }
        return lastAimAngle ?? (vehicleFacing >= 0 ? -0.58 : -.pi + 0.58)
    }

    func muzzlePoint(forAngle angle: CGFloat, recoil: CGFloat) -> CGPoint {
        let reach = Self.turretBarrelLength - recoil * 7.0
        return CGPoint(
            x: turretPivot.x + cos(angle) * reach,
            y: turretPivot.y + sin(angle) * reach
        )
    }

    var launcherOrigin: CGPoint {
        muzzlePoint(forAngle: effectiveAimAngle, recoil: turretRecoil)
    }

    init(autoStartTimer: Bool = true) {
        self.autoStartTimer = autoStartTimer
        loadSavedState()
        resetDrifts(seeded: true)
        seedFlakes(count: 68)
        seedWindRibbons()
        spawnInitialTargets()
        vehicleX = (vehicleMinX + vehicleMaxX) / 2
        if autoStartTimer {
            startLoop()
        }
    }

    private func loadSavedState() {
        if let rawSkin = UserDefaults.standard.string(forKey: Self.skinDefaultsKey),
           let savedSkin = VehicleSkin(rawValue: rawSkin) {
            vehicleSkin = savedSkin
        }

        if let rawLayer = UserDefaults.standard.string(forKey: Self.layerDefaultsKey),
           let savedLayer = OverlayLayerMode(rawValue: rawLayer) {
            overlayLayerMode = savedLayer
        }

        if let data = UserDefaults.standard.data(forKey: Self.galleryDefaultsKey),
           let decoded = try? JSONDecoder().decode([SnowGiantRecord].self, from: data) {
            giantHistory = decoded
            giantsBuilt = decoded.count
            let recent = decoded.suffix(6)
            completedGiants = recent.enumerated().map { idx, rec in
                CompletedGiant(
                    id: rec.id,
                    isLeftSide: idx % 2 == 0,
                    slotIndex: (idx / 2) % 3,
                    scale: CGFloat(rec.scale),
                    styleIndex: rec.styleIndex,
                    hopProgress: 1,
                    swayPhase: CGFloat(idx) * 1.1
                )
            }
        }
    }

    private func saveHistory() {
        if let data = try? JSONEncoder().encode(giantHistory) {
            UserDefaults.standard.set(data, forKey: Self.galleryDefaultsKey)
        }
    }

    func setVehicleSkin(_ skin: VehicleSkin) {
        vehicleSkin = skin
        UserDefaults.standard.set(skin.rawValue, forKey: Self.skinDefaultsKey)
        lastEventText = "Vehicle skin: \(skin.displayName)"
    }

    func cycleVehicleSkin() {
        let all = VehicleSkin.allCases
        let idx = all.firstIndex(of: vehicleSkin) ?? 0
        setVehicleSkin(all[(idx + 1) % all.count])
    }

    func setOverlayLayerMode(_ mode: OverlayLayerMode) {
        overlayLayerMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: Self.layerDefaultsKey)
        lastEventText = mode == .desktopScreen
            ? "Pinned to Desktop Screen behind regular apps"
            : "Floating above apps on screen"
    }

    func toggleOverlayLayerMode() {
        setOverlayLayerMode(overlayLayerMode == .desktopScreen ? .floatingOverlay : .desktopScreen)
    }

    func toggleClickThrough() {
        clickThrough.toggle()
        lastEventText = clickThrough
            ? "Click-through on • Clicks pass to desktop icons & apps (use snowflake menu bar icon to control)"
            : "Interactive mode • Click or drag anywhere to throw snowballs"
    }

    func setPaused(_ paused: Bool) {
        guard isPaused != paused else { return }
        isPaused = paused
        if paused {
            moveInput = 0
            isDragging = false
            showKeyboardPreview = false
            stopLoop()
            lastEventText = "Paused • Resume from the menu bar icon"
        } else {
            lastEventText = "Resumed • Snowball Game is active"
            if autoStartTimer {
                startLoop()
            }
        }
    }

    func togglePaused() {
        setPaused(!isPaused)
    }

    func startLoop() {
        timer?.invalidate()
        lastTick = ProcessInfo.processInfo.systemUptime
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let now = ProcessInfo.processInfo.systemUptime
                let dt = min(max(now - self.lastTick, 0), 0.05)
                self.lastTick = now
                self.step(dt: dt)
            }
        }
    }

    func stopLoop() {
        timer?.invalidate()
        timer = nil
    }

    func updateCanvasSize(_ newSize: CGSize) {
        guard newSize.width > 200, newSize.height > 180 else { return }
        canvasSize = newSize
        updateDockBounds(left: dockLeft, right: dockRight)
        for idx in targets.indices {
            targets[idx].center.x = min(max(targets[idx].center.x, 80), newSize.width - 120)
            targets[idx].center.y = min(max(targets[idx].center.y, 70), max(120, newSize.height - 170))
        }
    }

    func updateDockBounds(left: CGFloat, right: CGFloat) {
        let clampedLeft = max(0, min(left, max(0, canvasSize.width - 120)))
        let clampedRight = max(clampedLeft + 120, min(right, canvasSize.width))
        dockLeft = clampedLeft
        dockRight = clampedRight
        vehicleX = min(max(vehicleX, vehicleMinX), vehicleMaxX)
    }

    func setMoveInput(_ direction: CGFloat) {
        moveInput = direction == 0 ? 0 : (direction > 0 ? 1 : -1)
    }

    func toggleAutoDrive() {
        autoDrive.toggle()
        lastEventText = autoDrive
            ? "Auto-scoop enabled • Vehicle sweeps the Dock length"
            : "Manual drive • Use ←/→ or A/D to scoop and deliver snow"
    }

    func cycleWeatherMode() {
        let all = WeatherMode.allCases
        let idx = all.firstIndex(of: weatherMode) ?? 0
        setWeatherMode(all[(idx + 1) % all.count])
    }

    func toggleBlizzard() {
        setWeatherMode(weatherMode == .blizzard ? .calm : .blizzard)
    }

    func setWeatherMode(_ mode: WeatherMode) {
        weatherMode = mode
        switch mode {
        case .calm:
            lastEventText = "Calm snowfall across the desktop"
        case .flurry:
            lastEventText = "Brisk flurry building — extra snow drifting across the Dock"
            seedFlakes(count: 34)
        case .blizzard:
            lastEventText = "Blizzard sweeping across the screen! Wind curves snowballs"
            seedFlakes(count: 85)
        }
    }

    func dropSnowBurst() {
        for _ in 0..<54 {
            flakes.append(
                FallingFlake(
                    x: CGFloat.random(in: dockLeft...dockRight),
                    y: CGFloat.random(in: 0...160),
                    vx: CGFloat.random(in: -16...16),
                    vy: CGFloat.random(in: 74...142),
                    radius: CGFloat.random(in: 2.0...4.5),
                    opacity: Double.random(in: 0.7...0.95),
                    snowAmount: 3.0
                )
            )
        }
        lastEventText = "Fresh snowfall dropping onto the Dock!"
    }

    func resetGame() {
        score = 0
        throwsCount = 0
        hitsCount = 0
        streak = 0
        bestStreak = 0
        projectiles.removeAll()
        deliveryClods.removeAll()
        particles.removeAll()
        muzzleFlashes.removeAll()
        popups.removeAll()
        turretRecoil = 0
        vehicleBounce = 0
        lastAimAngle = nil
        giantProgress = 0.14
        currentScoops = 0
        currentHits = 0
        currentBuildSeconds = 0
        packedSnowballs = 3
        scoopProgress = 0.35
        carrySnow = 0
        vehicleTask = .scooping
        resetDrifts(seeded: true)
        spawnInitialTargets()
        vehicleX = (vehicleMinX + vehicleMaxX) / 2
        lastEventText = "Fresh snow laid across the Dock • Building Snow Giant #\(giantsBuilt + 1)"
    }

    func clearGallery() {
        giantHistory.removeAll()
        completedGiants.removeAll()
        giantsBuilt = 0
        UserDefaults.standard.removeObject(forKey: Self.galleryDefaultsKey)
    }

    func beginDrag(at point: CGPoint) {
        showKeyboardPreview = false
        isDragging = true
        dragStart = point
        dragCurrent = point
    }

    func updateDrag(at point: CGPoint) {
        if isDragging { dragCurrent = point }
    }

    func endDrag(at point: CGPoint) {
        guard isDragging else { return }
        dragCurrent = point
        isDragging = false
        let dx = dragStart.x - dragCurrent.x
        let dy = dragStart.y - dragCurrent.y
        if hypot(dx, dy) < 10 {
            launchSnowball(velocity: ballisticVelocity(from: turretPivot, to: point))
        } else {
            launchSnowball(velocity: clampedVelocity(dx: dx * Self.slingshotPowerScale, dy: dy * Self.slingshotPowerScale))
        }
    }

    func adjustAimAngle(by delta: CGFloat) {
        keyboardAimAngle = min(max(keyboardAimAngle + delta, 0.2), .pi - 0.2)
        showKeyboardPreview = true
    }

    func throwFromKeyboard() {
        showKeyboardPreview = false
        launchSnowball(velocity: CGVector(dx: cos(keyboardAimAngle) * keyboardPower, dy: -sin(keyboardAimAngle) * keyboardPower))
    }

    func launchSnowball(velocity: CGVector) {
        guard packedSnowballs > 0 else {
            lastEventText = "Hopper empty — scooping more snow across the Dock!"
            autoDrive = true
            return
        }
        packedSnowballs -= 1
        let clamped = clampedVelocity(dx: velocity.dx, dy: velocity.dy)
        if abs(clamped.dx) > 15 { vehicleFacing = clamped.dx >= 0 ? 1 : -1 }
        let aim = atan2(clamped.dy, clamped.dx)
        lastAimAngle = aim
        let muzzle = muzzlePoint(forAngle: aim, recoil: 0)
        turretRecoil = 1.0
        vehicleBounce = 1.0
        projectiles.append(SnowballProjectile(position: muzzle, velocity: clamped, trail: [muzzle]))
        throwsCount += 1
        muzzleFlashes.append(MuzzleFlash(position: muzzle, angle: aim))
        spawnMuzzleBlast(at: muzzle, angle: aim)
    }

    func predictedTrajectoryPoints() -> [CGPoint] {
        guard let vel = currentAimVelocity() else { return [] }
        let windAccel = currentWind * 0.72
        var pts: [CGPoint] = []
        for i in 1...16 {
            let t = CGFloat(i) * 0.052
            let x = launcherOrigin.x + vel.dx * t + 0.5 * windAccel * t * t
            let y = launcherOrigin.y + vel.dy * t + 0.5 * Self.gravity * t * t
            if y > dockTopY || x < -10 || x > canvasSize.width + 10 { break }
            pts.append(CGPoint(x: x, y: y))
        }
        return pts
    }

    func ballisticVelocity(from start: CGPoint, to destination: CGPoint) -> CGVector {
        let dx = destination.x - start.x
        let dy = destination.y - start.y
        let flightTime = min(max(hypot(dx, dy) / 560, 0.38), 1.05)
        return clampedVelocity(dx: dx / flightTime, dy: (dy - 0.5 * Self.gravity * flightTime * flightTime) / flightTime)
    }

    func step(dt: TimeInterval) {
        guard !isPaused else { return }
        let safeDt = min(max(dt, 0), 0.05)
        let fdt = CGFloat(safeDt)
        activeGiantPulse = max(0, activeGiantPulse - fdt * 3.5)
        turretRecoil = max(0, turretRecoil - fdt * 5.2)
        vehicleBounce = max(0, vehicleBounce - fdt * 6.0)
        currentBuildSeconds += safeDt

        windPhase += fdt * (weatherMode == .blizzard ? 2.1 : 1.0)
        let gust = sin(windPhase) * 0.65 + sin(windPhase * 2.3 + 1.1) * 0.35
        let targetWind: CGFloat = weatherMode == .blizzard ? (290 + gust * 115) : (weatherMode == .flurry ? (105 + gust * 45) : (gust * 14))
        currentWind += (targetWind - currentWind) * min(1, fdt * 3.2)

        if weatherMode != .calm {
            let mult: CGFloat = weatherMode == .blizzard ? 1.0 : 0.45
            for idx in windRibbons.indices {
                windRibbons[idx].x += windRibbons[idx].speed * mult * fdt
                windRibbons[idx].y += 65 * mult * fdt
                if windRibbons[idx].x > canvasSize.width + windRibbons[idx].len {
                    windRibbons[idx].x = -windRibbons[idx].len - CGFloat.random(in: 0...140)
                    windRibbons[idx].y = CGFloat.random(in: 20...max(160, canvasSize.height - 40))
                }
            }
        }

        updateFallingSnow(dt: fdt)
        updateVehicle(dt: safeDt, fdt: fdt)
        updateDeliveryClods(dt: fdt)
        updateCompletedGiants(dt: fdt)
        updateProjectiles(dt: fdt)
        updateTargets(dt: fdt)
        updateParticles(dt: safeDt)
        updateMuzzleFlashes(dt: safeDt)
        updatePopups(dt: safeDt)

        let cap = weatherMode == .blizzard ? 210 : (weatherMode == .flurry ? 128 : 74)
        let rate: CGFloat = weatherMode == .blizzard ? 110 : (weatherMode == .flurry ? 52 : 24)
        if flakes.count < cap && CGFloat.random(in: 0...1) < fdt * rate {
            seedFlakes(count: weatherMode == .blizzard ? 3 : 1)
        }
    }

    private func updateVehicle(dt: TimeInterval, fdt: CGFloat) {
        let minX = vehicleMinX
        let dropOffX = vehicleMaxX
        var targetDir = moveInput

        if targetDir != 0 {
            vehicleTask = .scooping
            let desiredVx = targetDir * Self.vehicleSpeed
            vehicleVx += (desiredVx - vehicleVx) * min(1, fdt * 9)
            vehicleX = min(max(vehicleX + vehicleVx * fdt, minX), dropOffX)
            vehicleFacing = targetDir > 0 ? 1 : -1
            wheelAngle += (vehicleVx * fdt) / 8
            let plowX = vehicleX + vehicleFacing * (Self.vehicleWidth / 2 - 2)
            let scooped = scoopSnow(atX: plowX, dt: fdt)
            if scooped > 0 { handleScoopedSnow(plowX: plowX, scooped: scooped) }
            if carrySnow > 0.12 && vehicleX >= dropOffX - 20 { tossLittleSnowToGiant() }
            return
        }

        if !autoDrive {
            vehicleVx *= 0.85
            return
        }

        if vehicleTask == .depositing {
            vehicleVx *= 0.8
            vehicleFacing = 1
            depositCooldown -= dt
            if depositCooldown <= 0 { vehicleTask = .scooping }
            return
        }

        // Full end-to-end Dock sweep while auto-scoop is enabled:
        // .scooping travels all the way to the left edge, .delivering sweeps all the way back to the giant.
        if vehicleTask == .scooping {
            let diff = minX - vehicleX
            if abs(diff) <= 6 {
                vehicleTask = .delivering
                targetDir = 1
            } else {
                targetDir = -1
            }
        }

        if vehicleTask == .delivering {
            let diff = dropOffX - vehicleX
            if abs(diff) <= 6 {
                if carrySnow > 0.01 {
                    tossLittleSnowToGiant()
                }
                vehicleTask = .depositing
                depositCooldown = 0.28
                targetDir = 0
            } else {
                targetDir = 1
            }
        }

        let desiredVx = targetDir * Self.vehicleSpeed
        vehicleVx += (desiredVx - vehicleVx) * min(1, fdt * 8.5)
        vehicleX = min(max(vehicleX + vehicleVx * fdt, minX), dropOffX)
        if abs(vehicleVx) > 8 {
            vehicleFacing = vehicleVx >= 0 ? 1 : -1
            wheelAngle += (vehicleVx * fdt) / 8
        }

        let plowX = vehicleX + vehicleFacing * (Self.vehicleWidth / 2 - 2)
        let scooped = scoopSnow(atX: plowX, dt: fdt)
        if scooped > 0 { handleScoopedSnow(plowX: plowX, scooped: scooped) }
    }

    private func handleScoopedSnow(plowX: CGFloat, scooped: CGFloat) {
        if Double.random(in: 0...1) < 0.72 {
            particles.append(
                SnowParticle(
                    position: CGPoint(x: plowX, y: dockTopY - 6),
                    velocity: CGPoint(x: vehicleFacing * CGFloat.random(in: 18...62), y: CGFloat.random(in: -84 ... -36)),
                    radius: CGFloat.random(in: 1.8...3.8),
                    alpha: 0.9,
                    life: 0,
                    maxLife: 0.34,
                    isAccent: false
                )
            )
        }
        carrySnow = min(1.0, carrySnow + scooped * 0.025)
        if packedSnowballs < Self.maxPackedSnowballs {
            scoopProgress += scooped * 0.024
            if scoopProgress >= 1 {
                scoopProgress -= 1
                packedSnowballs += 1
            }
        }
    }

    private func tossLittleSnowToGiant() {
        guard carrySnow > 0.01 else { return }
        let amount = min(carrySnow, 0.85)
        carrySnow = max(0, carrySnow - amount)
        let increment = 0.055 + amount * 0.085
        let start = CGPoint(x: vehicleX + 34, y: dockTopY - 16)
        let tip = activeGiantDepositPoint()
        deliveryClods.append(
            DeliveryClod(position: start, start: start, target: tip, radius: 4.5 + amount * 4.5, amount: increment)
        )
    }

    private func activeGiantDepositPoint() -> CGPoint {
        if giantProgress < 0.42 {
            return CGPoint(x: giantBuildX, y: dockTopY - (8 + (giantProgress / 0.42) * 34))
        } else if giantProgress < 0.74 {
            return CGPoint(x: giantBuildX, y: dockTopY - (48 + ((giantProgress - 0.42) / 0.32) * 30))
        }
        return CGPoint(x: giantBuildX, y: dockTopY - (82 + ((giantProgress - 0.74) / 0.26) * 22))
    }

    private func updateDeliveryClods(dt: CGFloat) {
        deliveryClods = deliveryClods.compactMap { c in
            var copy = c
            copy.t += dt / copy.duration
            if copy.t >= 1 {
                applySnowToGiant(at: copy.target, amount: copy.amount)
                return nil
            }
            let lift = sin(copy.t * .pi) * 34
            copy.position = CGPoint(
                x: copy.start.x + (copy.target.x - copy.start.x) * copy.t,
                y: copy.start.y + (copy.target.y - copy.start.y) * copy.t - lift
            )
            return copy
        }
    }

    private func applySnowToGiant(at point: CGPoint, amount: CGFloat) {
        giantProgress += amount
        currentScoops += 1
        activeGiantPulse = 1.0
        spawnSplat(at: point, count: 8, accent: false)

        if giantProgress >= 1.0 {
            giantProgress = 0.04
            let idx = giantsBuilt
            let number = idx + 1
            giantsBuilt = number
            let scale = 0.92 + CGFloat(idx % 3) * 0.14
            let secs = max(1, Int(currentBuildSeconds.rounded()))
            let badge: String
            if number == 1 { badge = "First Giant" }
            else if secs <= 28 { badge = "Speed Builder" }
            else if currentHits >= 3 { badge = "Sharp Shooter" }
            else if scale >= 1.14 { badge = "Colossus" }
            else if currentScoops >= 14 { badge = "Snow Sweeper" }
            else { badge = "Winter Artisan" }

            let record = SnowGiantRecord(
                id: UUID(),
                number: number,
                name: "\(Self.giantNames[idx % Self.giantNames.count]) #\(number)",
                completedAt: Date(),
                buildTimeSeconds: secs,
                scoopsDelivered: currentScoops,
                hitsDuringBuild: currentHits,
                heightMeters: (1.75 + Double(scale) * 0.55 + Double(min(currentScoops, 20)) * 0.02),
                scale: Double(scale),
                styleIndex: idx,
                badgeTitle: badge
            )
            giantHistory.append(record)
            saveHistory()

            currentScoops = 0
            currentHits = 0
            currentBuildSeconds = 0

            completedGiants.append(
                CompletedGiant(
                    id: record.id,
                    isLeftSide: idx % 2 == 0,
                    slotIndex: (idx / 2) % 3,
                    scale: scale,
                    styleIndex: idx,
                    swayPhase: CGFloat.random(in: 0...(2 * .pi))
                )
            )
            if completedGiants.count > 6 { completedGiants.removeFirst() }
            spawnSplat(at: CGPoint(x: giantBuildX, y: dockTopY - 72), count: 28, accent: true)
            popups.append(FloatingScorePopup(position: CGPoint(x: giantBuildX, y: dockTopY - 122), text: "Snow Giant #\(giantsBuilt)!", alpha: 1, life: 0))
            lastEventText = "Snow Giant #\(giantsBuilt) complete! Gathering snow for the next one"
        } else {
            let pct = min(100, Int((giantProgress * 100).rounded()))
            popups.append(FloatingScorePopup(position: CGPoint(x: point.x, y: point.y - 14), text: "+snow • \(pct)%", alpha: 0.95, life: 0))
            lastEventText = "Building Snow Giant #\(giantsBuilt + 1) (\(giantStageLabel) • \(pct)%)"
        }
    }

    private func updateCompletedGiants(dt: CGFloat) {
        for idx in completedGiants.indices {
            completedGiants[idx].swayPhase += dt * 1.4
            completedGiants[idx].hopProgress = min(1, completedGiants[idx].hopProgress + dt * 2.4)
        }
    }

    func addSnow(atX x: CGFloat, amount: CGFloat) {
        let center = binIndex(forX: x)
        let weights: [CGFloat] = [0.45, 1.0, 0.45]
        for offset in -1...1 {
            let idx = center + offset
            if driftBins.indices.contains(idx) {
                driftBins[idx] = min(Self.maxDriftHeight, driftBins[idx] + amount * weights[offset + 1])
            }
        }
    }

    private func scoopSnow(atX x: CGFloat, dt: CGFloat) -> CGFloat {
        let center = binIndex(forX: x)
        let rate = 20 * dt
        var total: CGFloat = 0
        for offset in -1...1 {
            let idx = center + offset
            if driftBins.indices.contains(idx) && driftBins[idx] > 0.08 {
                let take = min(driftBins[idx], rate * (offset == 0 ? 1.0 : 0.65))
                driftBins[idx] -= take
                if driftBins[idx] < 0.12 {
                    total += driftBins[idx]
                    driftBins[idx] = 0
                } else {
                    total += take
                }
            }
        }
        return total
    }

    private func updateFallingSnow(dt: CGFloat) {
        var surviving: [FallingFlake] = []
        let boost: CGFloat = weatherMode == .blizzard ? 1.85 : (weatherMode == .flurry ? 1.28 : 1.0)
        for var f in flakes {
            f.x += (f.vx + currentWind * (0.7 + f.radius * 0.14) + sin(f.y * 0.025) * 8) * dt
            f.y += f.vy * boost * dt
            if f.x >= dockLeft && f.x <= dockRight {
                let idx = binIndex(forX: f.x)
                if f.y >= dockTopY - driftBins[idx] {
                    addSnow(atX: f.x, amount: f.snowAmount * (weatherMode == .blizzard ? 1.2 : 1.0))
                    continue
                }
            }
            if f.y > canvasSize.height + 10 { continue }
            if f.x < -16 { f.x = canvasSize.width + 10 }
            if f.x > canvasSize.width + 16 { f.x = -10 }
            surviving.append(f)
        }
        flakes = surviving
    }

    private func updateProjectiles(dt: CGFloat) {
        let r = Self.snowballRadius
        var surviving: [SnowballProjectile] = []
        for var p in projectiles {
            p.velocity.dx += (currentWind * 0.72) * dt
            p.velocity.dy += Self.gravity * dt
            p.position.x += p.velocity.dx * dt
            p.position.y += p.velocity.dy * dt
            if p.trail.count > 24 { p.trail.removeFirst() }
            p.trail.append(p.position)

            var didHit = false
            for idx in targets.indices where !targets[idx].isHit {
                if hypot(p.position.x - targets[idx].center.x, p.position.y - targets[idx].center.y) <= r + targets[idx].radius {
                    handleTargetHit(index: idx)
                    didHit = true
                    break
                }
            }
            if didHit { continue }

            if p.position.x >= canvasSize.width - r {
                p.position.x = canvasSize.width - r
                p.velocity.dx = -abs(p.velocity.dx) * 0.55
            } else if p.position.x <= r {
                p.position.x = r
                p.velocity.dx = abs(p.velocity.dx) * 0.55
            }

            let overDock = p.position.x >= dockLeft - 4 && p.position.x <= dockRight + 4
            let floorY = dockTopY - r
            if p.position.y >= floorY {
                p.position.y = floorY
                if overDock && p.bounces < 1 && abs(p.velocity.dy) > 150 {
                    p.bounces += 1
                    p.velocity.dy = -abs(p.velocity.dy) * Self.bounceRestitution
                    p.velocity.dx *= Self.bounceFriction
                    surviving.append(p)
                } else {
                    spawnSplat(at: CGPoint(x: p.position.x, y: dockTopY), count: 14, accent: false)
                    if overDock {
                        addSnow(atX: p.position.x, amount: 4.5)
                    }
                    streak = 0
                }
                continue
            }
            surviving.append(p)
        }
        projectiles = surviving
    }

    private func handleTargetHit(index: Int) {
        targets[index].isHit = true
        score += 1
        hitsCount += 1
        currentHits += 1
        streak += 1
        bestStreak = max(bestStreak, streak)
        let c = targets[index].center
        spawnSplat(at: c, count: 24, accent: true)
        for _ in 0..<6 {
            flakes.append(FallingFlake(x: CGFloat.random(in: dockLeft...dockRight), y: CGFloat.random(in: 10...90), vx: 0, vy: 115, radius: 2.8, opacity: 0.9, snowAmount: 3.0))
        }
        popups.append(FloatingScorePopup(position: CGPoint(x: c.x, y: c.y - 26), text: streak > 1 ? "+1 (\(streak)x)" : "+1", alpha: 1, life: 0))
    }

    func spawnInitialTargets() {
        targets = (0..<3).map { createRandomTarget(slot: $0) }
    }

    func createRandomTarget(slot: Int) -> TargetEntity {
        let styles = TargetStyle.allCases
        let minX: CGFloat = 110
        let maxX = max(minX + 120, canvasSize.width - 150)
        let minY: CGFloat = 82
        let maxY = max(minY + 100, dockTopY - 170)
        let zoneW = (maxX - minX) / 3
        let zMin = minX + zoneW * CGFloat(slot % 3) + 18
        let zMax = max(zMin + 20, minX + zoneW * CGFloat((slot % 3) + 1) - 18)
        return TargetEntity(center: CGPoint(x: CGFloat.random(in: zMin...zMax), y: CGFloat.random(in: minY...maxY)), radius: 24, style: styles[slot % styles.count], bobPhase: CGFloat.random(in: 0...(2 * .pi)))
    }

    private func updateTargets(dt: CGFloat) {
        for idx in targets.indices {
            targets[idx].bobPhase += dt * 1.9
            if targets[idx].isHit {
                targets[idx].popScale -= dt * 4.5
                if targets[idx].popScale <= 0.05 { targets[idx] = createRandomTarget(slot: idx) }
            } else if targets[idx].popScale < 1 {
                targets[idx].popScale = min(1, targets[idx].popScale + dt * 4.5)
            }
        }
    }

    private func currentAimVelocity() -> CGVector? {
        if isDragging {
            let dx = dragStart.x - dragCurrent.x
            let dy = dragStart.y - dragCurrent.y
            return hypot(dx, dy) < 10 ? ballisticVelocity(from: turretPivot, to: dragCurrent) : clampedVelocity(dx: dx * Self.slingshotPowerScale, dy: dy * Self.slingshotPowerScale)
        }
        if showKeyboardPreview {
            return CGVector(dx: cos(keyboardAimAngle) * keyboardPower, dy: -sin(keyboardAimAngle) * keyboardPower)
        }
        return nil
    }

    private func binIndex(forX x: CGFloat) -> Int {
        min(driftBins.count - 1, max(0, Int(floor(((x - dockLeft) / dockSpanWidth) * CGFloat(driftBins.count)))))
    }

    private func resetDrifts(seeded: Bool) {
        driftBins = (0..<Self.driftBinsCount).map { i in
            guard seeded else { return 0 }
            if i > Self.driftBinsCount - 4 { return 3.0 }
            return max(5.5, min(16.5, 11.0 + sin((CGFloat(i) / CGFloat(Self.driftBinsCount)) * .pi * 2.8) * 3.8))
        }
    }

    private func seedFlakes(count: Int) {
        for _ in 0..<count {
            let overDock = Double.random(in: 0...1) < 0.72
            let x = overDock
                ? CGFloat.random(in: dockLeft...dockRight)
                : CGFloat.random(in: 0...max(1, canvasSize.width))
            flakes.append(
                FallingFlake(
                    x: x,
                    y: count > 5 ? CGFloat.random(in: 0...dockTopY) : -8,
                    vx: CGFloat.random(in: -12...12),
                    vy: CGFloat.random(in: 38...88),
                    radius: CGFloat.random(in: 1.5...4.0),
                    opacity: Double.random(in: 0.35...0.85),
                    snowAmount: 1.85
                )
            )
        }
    }

    private func seedWindRibbons() {
        windRibbons = (0..<14).map { _ in
            WindRibbon(
                x: CGFloat.random(in: 0...canvasSize.width),
                y: CGFloat.random(in: 20...max(180, canvasSize.height - 40)),
                len: CGFloat.random(in: 120...310),
                speed: CGFloat.random(in: 520...960),
                alpha: Double.random(in: 0.08...0.22)
            )
        }
    }

    private func clampedVelocity(dx: CGFloat, dy: CGFloat) -> CGVector {
        let speed = hypot(dx, dy)
        guard speed > Self.maxLaunchSpeed, speed > 0 else { return CGVector(dx: dx, dy: dy) }
        return CGVector(dx: (dx / speed) * Self.maxLaunchSpeed, dy: (dy / speed) * Self.maxLaunchSpeed)
    }

    private func spawnSplat(at point: CGPoint, count: Int, accent: Bool) {
        for i in 0..<count {
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let speed = CGFloat.random(in: 60...250)
            particles.append(SnowParticle(position: point, velocity: CGPoint(x: cos(angle) * speed, y: sin(angle) * speed - 65), radius: CGFloat.random(in: 2.2...5.6), alpha: 1, life: 0, maxLife: Double.random(in: 0.38...0.8), isAccent: accent && i % 3 == 0))
        }
    }

    private func spawnMuzzleBlast(at point: CGPoint, angle: CGFloat) {
        for _ in 0..<14 {
            let spread = angle + CGFloat.random(in: -0.42...0.42)
            let speed = CGFloat.random(in: 110...290)
            particles.append(
                SnowParticle(
                    position: point,
                    velocity: CGPoint(x: cos(spread) * speed, y: sin(spread) * speed),
                    radius: CGFloat.random(in: 2.4...5.8),
                    alpha: 0.95,
                    life: 0,
                    maxLife: Double.random(in: 0.24...0.52),
                    isAccent: false
                )
            )
        }
        for _ in 0..<4 {
            let spread = angle + CGFloat.random(in: -0.30...0.30)
            let speed = CGFloat.random(in: 180...340)
            particles.append(
                SnowParticle(
                    position: point,
                    velocity: CGPoint(x: cos(spread) * speed, y: sin(spread) * speed),
                    radius: CGFloat.random(in: 1.8...3.4),
                    alpha: 1.0,
                    life: 0,
                    maxLife: Double.random(in: 0.16...0.30),
                    isAccent: true
                )
            )
        }
    }

    private func updateMuzzleFlashes(dt: TimeInterval) {
        muzzleFlashes = muzzleFlashes.compactMap { flash in
            var copy = flash
            copy.life += dt
            return copy.life < copy.maxLife ? copy : nil
        }
    }

    private func updateParticles(dt: TimeInterval) {
        let fdt = CGFloat(dt)
        particles = particles.compactMap { p in
            var copy = p
            copy.life += dt
            guard copy.life < copy.maxLife else { return nil }
            copy.velocity.y += 420 * fdt
            copy.position.x += copy.velocity.x * fdt
            copy.position.y += copy.velocity.y * fdt
            copy.alpha = max(0, 1 - copy.life / copy.maxLife)
            return copy
        }
    }

    private func updatePopups(dt: TimeInterval) {
        popups = popups.compactMap { pop in
            var copy = pop
            copy.life += dt
            guard copy.life < copy.maxLife else { return nil }
            copy.position.y -= CGFloat(dt) * 36
            copy.alpha = max(0, 1 - copy.life / copy.maxLife)
            return copy
        }
    }
}
