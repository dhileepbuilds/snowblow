import AppKit
import ApplicationServices
import Combine
import SwiftUI

struct ScreenOverlayLayout {
    let frame: NSRect
    let dockTopClearance: CGFloat

    static func compute(screenFrame: NSRect, visibleFrame: NSRect) -> ScreenOverlayLayout {
        // Spans the entire visible desktop above the Dock from left edge to right edge.
        let clearance = visibleFrame.minY - screenFrame.minY
        return ScreenOverlayLayout(frame: visibleFrame, dockTopClearance: clearance)
    }
}

struct MeasuredDockSpan {
    let left: CGFloat
    let right: CGFloat
    let source: String

    var width: CGFloat { max(0, right - left) }
}

@MainActor
enum DockFrameMeasurer {
    static func measure(screenFrame: NSRect, visibleFrame: NSRect) -> MeasuredDockSpan {
        if let axSpan = measureViaAccessibility(visibleFrame: visibleFrame) {
            return axSpan
        }
        if let winSpan = measureViaWindowList(screenFrame: screenFrame, visibleFrame: visibleFrame) {
            return winSpan
        }
        return estimateViaDockDefaults(visibleFrame: visibleFrame)
    }

    private static func measureViaAccessibility(visibleFrame: NSRect) -> MeasuredDockSpan? {
        guard let dockApp = NSWorkspace.shared.runningApplications.first(where: {
            $0.bundleIdentifier == "com.apple.dock"
        }) else {
            return nil
        }

        let dockElement = AXUIElementCreateApplication(dockApp.processIdentifier)
        var childrenRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(dockElement, kAXChildrenAttribute as CFString, &childrenRef) == .success,
              let children = childrenRef as? [AXUIElement] else {
            return nil
        }

        for child in children {
            var roleRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(child, kAXRoleAttribute as CFString, &roleRef) == .success,
                  let role = roleRef as? String,
                  role == kAXListRole else {
                continue
            }

            guard let pos = copyCGPoint(from: child, attribute: kAXPositionAttribute as CFString),
                  let size = copyCGSize(from: child, attribute: kAXSizeAttribute as CFString),
                  size.width > 120,
                  size.width <= visibleFrame.width else {
                continue
            }

            let localLeft = max(0, pos.x - visibleFrame.minX)
            let localRight = min(visibleFrame.width, localLeft + size.width)
            if localRight - localLeft > 120 {
                return MeasuredDockSpan(left: localLeft, right: localRight, source: "ax")
            }
        }
        return nil
    }

    private static func measureViaWindowList(screenFrame: NSRect, visibleFrame: NSRect) -> MeasuredDockSpan? {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let windowList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }

        for entry in windowList {
            guard let owner = entry[kCGWindowOwnerName as String] as? String,
                  owner == "Dock",
                  let layer = entry[kCGWindowLayer as String] as? Int,
                  layer >= 20,
                  let bounds = entry[kCGWindowBounds as String] as? [String: Any],
                  let x = bounds["X"] as? CGFloat,
                  let width = bounds["Width"] as? CGFloat,
                  let height = bounds["Height"] as? CGFloat else {
                continue
            }

            // Skip full-screen invisible Dock container windows; accept only the real Dock pill width.
            guard height > 24, height < 220, width > 120, width < screenFrame.width - 12 else {
                continue
            }

            let localLeft = max(0, x - visibleFrame.minX)
            let localRight = min(visibleFrame.width, localLeft + width)
            if localRight - localLeft > 120 {
                return MeasuredDockSpan(left: localLeft, right: localRight, source: "window")
            }
        }
        return nil
    }

    private static func estimateViaDockDefaults(visibleFrame: NSRect) -> MeasuredDockSpan {
        let defaults = UserDefaults(suiteName: "com.apple.dock")
        let configuredTile = defaults?.double(forKey: "tilesize") ?? 0
        let tileSize = CGFloat(configuredTile > 16 ? configuredTile : 54.0)
        let persistentApps = (defaults?.array(forKey: "persistent-apps") ?? []).count
        let persistentOthers = (defaults?.array(forKey: "persistent-others") ?? []).count
        let showRecents = defaults?.object(forKey: "show-recents") as? Bool ?? true
        let recentsAllowance = showRecents ? 3 : 0

        // Finder + persistent apps + recents + folders/stacks + Trash
        let totalItems = max(6, 2 + persistentApps + persistentOthers + recentsAllowance)
        let itemStep = tileSize + 8.0
        let estimatedWidth = min(
            visibleFrame.width - 36,
            max(280, CGFloat(totalItems) * itemStep + 34)
        )
        let left = (visibleFrame.width - estimatedWidth) / 2
        return MeasuredDockSpan(left: left, right: left + estimatedWidth, source: "defaults")
    }

    private static func copyCGPoint(from element: AXUIElement, attribute: CFString) -> CGPoint? {
        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute, &ref) == .success,
              let value = ref,
              CFGetTypeID(value) == AXValueGetTypeID() else {
            return nil
        }
        var point = CGPoint.zero
        return AXValueGetValue(value as! AXValue, .cgPoint, &point) ? point : nil
    }

    private static func copyCGSize(from element: AXUIElement, attribute: CFString) -> CGSize? {
        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute, &ref) == .success,
              let value = ref,
              CFGetTypeID(value) == AXValueGetTypeID() else {
            return nil
        }
        var size = CGSize.zero
        return AXValueGetValue(value as! AXValue, .cgSize, &size) ? size : nil
    }
}

@MainActor
final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
final class TransparentContainerView: NSView {
    override var isOpaque: Bool { false }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        configureTransparency()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        configureTransparency()
    }

    func configureTransparency() {
        wantsLayer = true
        layer?.isOpaque = false
        layer?.backgroundColor = NSColor.clear.cgColor
    }
}

@MainActor
final class TransparentHostingView<Content: View>: NSHostingView<Content> {
    override var isOpaque: Bool { false }

    required init(rootView: Content) {
        super.init(rootView: rootView)
        configureTransparency()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        configureTransparency()
    }

    override func layout() {
        super.layout()
        configureTransparency()
    }

    func configureTransparency() {
        wantsLayer = true
        layer?.isOpaque = false
        layer?.backgroundColor = NSColor.clear.cgColor
        sizingOptions = []
        safeAreaRegions = []
    }
}

@MainActor
final class FloatingWindowController: NSWindowController, NSWindowDelegate {
    let gameModel: GameModel
    private var keyMonitor: Any?
    private var keyUpMonitor: Any?
    private var screenObserver: NSObjectProtocol?
    private var dockPollTimer: Timer?
    private var cancellables: Set<AnyCancellable> = []
    private var galleryWindow: NSWindow?

    init(gameModel: GameModel) {
        self.gameModel = gameModel

        let initialFrame = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame ?? .zero
        let window = OverlayWindow(
            contentRect: initialFrame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: true
        )
        window.title = "Snowball Screen Game"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.isMovable = false
        window.isMovableByWindowBackground = false
        window.animationBehavior = .none
        window.acceptsMouseMovedEvents = true
        window.ignoresMouseEvents = gameModel.clickThrough
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        window.level = Self.windowLevel(for: gameModel.overlayLayerMode)

        super.init(window: window)
        window.delegate = self

        let container = TransparentContainerView(frame: window.contentRect(forFrameRect: window.frame))
        let hosting = TransparentHostingView(rootView: GameView(model: gameModel))
        hosting.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(hosting)

        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: container.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        window.contentView = container
        window.invalidateShadow()

        fitToMainScreenAboveDock()
        installObservers()
        installKeyboardMonitors()
        installScreenChangeObserver()
        installDockPollTimer()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    static func windowLevel(for mode: OverlayLayerMode) -> NSWindow.Level {
        switch mode {
        case .desktopScreen:
            return NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        case .floatingOverlay:
            return .floating
        }
    }

    func teardown() {
        cancellables.removeAll()
        dockPollTimer?.invalidate()
        dockPollTimer = nil
        galleryWindow?.close()
        galleryWindow = nil

        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        if let keyUpMonitor {
            NSEvent.removeMonitor(keyUpMonitor)
            self.keyUpMonitor = nil
        }
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
            self.screenObserver = nil
        }
    }

    func applyOverlaySettings() {
        guard let window else { return }
        if gameModel.isPaused {
            window.orderOut(nil)
            return
        }
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = Self.windowLevel(for: gameModel.overlayLayerMode)
        window.ignoresMouseEvents = gameModel.clickThrough
        window.invalidateShadow()

        if let container = window.contentView as? TransparentContainerView {
            container.configureTransparency()
            for case let hosting as TransparentHostingView<GameView> in container.subviews {
                hosting.configureTransparency()
            }
        }

        if gameModel.overlayLayerMode == .desktopScreen {
            window.orderFrontRegardless()
        } else {
            window.orderFront(nil)
        }
    }

    func fitToMainScreenAboveDock() {
        guard let window else { return }
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }

        let layout = ScreenOverlayLayout.compute(
            screenFrame: screen.frame,
            visibleFrame: screen.visibleFrame
        )
        window.setFrame(layout.frame, display: true, animate: false)
        applyOverlaySettings()
        gameModel.updateCanvasSize(layout.frame.size)
        let dockSpan = refreshDockBounds(screenFrame: screen.frame, visibleFrame: screen.visibleFrame)

        print(
            String(
                format: "[SnowballScreenGame] screen.frame=%@ visibleFrame=%@ dockInset=%.1fpt dockSpan=%.0f..%.0f(%.0fpt,%@) mode=%@ clickThrough=%d level=%ld",
                NSStringFromRect(screen.frame),
                NSStringFromRect(screen.visibleFrame),
                layout.dockTopClearance,
                dockSpan.left,
                dockSpan.right,
                dockSpan.width,
                dockSpan.source,
                gameModel.overlayLayerMode.rawValue,
                gameModel.clickThrough ? 1 : 0,
                window.level.rawValue
            )
        )
    }

    @discardableResult
    private func refreshDockBounds(screenFrame: NSRect, visibleFrame: NSRect) -> MeasuredDockSpan {
        let span = DockFrameMeasurer.measure(screenFrame: screenFrame, visibleFrame: visibleFrame)
        gameModel.updateDockBounds(left: span.left, right: span.right)
        return span
    }

    private func installDockPollTimer() {
        dockPollTimer?.invalidate()
        dockPollTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, !self.gameModel.isPaused, let screen = NSScreen.main ?? NSScreen.screens.first else { return }
                self.refreshDockBounds(screenFrame: screen.frame, visibleFrame: screen.visibleFrame)
            }
        }
    }

    func showAndFocus() {
        guard !gameModel.isPaused else {
            window?.orderOut(nil)
            return
        }
        applyOverlaySettings()
        if gameModel.overlayLayerMode == .floatingOverlay && !gameModel.clickThrough {
            showWindow(nil)
            window?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        } else {
            window?.orderFrontRegardless()
        }
    }

    private func installObservers() {
        gameModel.$overlayLayerMode
            .dropFirst()
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.applyOverlaySettings()
                }
            }
            .store(in: &cancellables)

        gameModel.$clickThrough
            .dropFirst()
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.applyOverlaySettings()
                }
            }
            .store(in: &cancellables)

        gameModel.$isPaused
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] paused in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if paused {
                        self.dockPollTimer?.invalidate()
                        self.dockPollTimer = nil
                        self.window?.orderOut(nil)
                    } else {
                        self.installDockPollTimer()
                        self.fitToMainScreenAboveDock()
                        self.showAndFocus()
                    }
                }
            }
            .store(in: &cancellables)

        gameModel.$showGallery
            .removeDuplicates()
            .sink { [weak self] shouldShow in
                Task { @MainActor [weak self] in
                    if shouldShow {
                        self?.presentGalleryWindow()
                    } else {
                        self?.closeGalleryWindow()
                    }
                }
            }
            .store(in: &cancellables)
    }

    private func presentGalleryWindow() {
        if let existing = galleryWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let panel = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 680, height: 460),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        panel.title = "Snow Giants Gallery"
        panel.isReleasedWhenClosed = false
        panel.level = .floating
        panel.delegate = self
        panel.contentView = NSHostingView(rootView: SnowGiantGallerySheet(model: gameModel))
        panel.center()
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        galleryWindow = panel
    }

    private func closeGalleryWindow() {
        guard let panel = galleryWindow else { return }
        galleryWindow = nil
        panel.close()
    }

    func windowWillClose(_ notification: Notification) {
        if let closed = notification.object as? NSWindow, closed === galleryWindow {
            galleryWindow = nil
            if gameModel.showGallery {
                gameModel.showGallery = false
            }
        }
    }

    private func installKeyboardMonitors() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let keyCode = event.keyCode
            let hasModifiers = !event.modifierFlags.intersection([.command, .option, .control]).isEmpty
            let handled = MainActor.assumeIsolated {
                guard let self, !self.gameModel.isPaused else { return false }
                switch keyCode {
                case 123, 0: // Left Arrow / A: drive vehicle left
                    self.gameModel.setMoveInput(-1)
                    return true
                case 124, 2: // Right Arrow / D: drive vehicle right
                    self.gameModel.setMoveInput(1)
                    return true
                case 126, 13: // Up Arrow / W: raise launch angle
                    self.gameModel.adjustAimAngle(by: 0.06)
                    return true
                case 125, 1: // Down Arrow / S: lower launch angle
                    self.gameModel.adjustAimAngle(by: -0.06)
                    return true
                case 49, 36: // Space / Return: throw snowball
                    self.gameModel.throwFromKeyboard()
                    return true
                case 15: // R: reset game & snow
                    if !hasModifiers {
                        self.gameModel.resetGame()
                        return true
                    }
                    return false
                case 11: // B: toggle Blizzard
                    if !hasModifiers {
                        self.gameModel.toggleBlizzard()
                        return true
                    }
                    return false
                case 5: // G: toggle Snow Giants Gallery
                    if !hasModifiers {
                        self.gameModel.showGallery.toggle()
                        return true
                    }
                    return false
                case 9: // V: cycle vehicle skin
                    if !hasModifiers {
                        self.gameModel.cycleVehicleSkin()
                        return true
                    }
                    return false
                case 37: // L: toggle Desktop Screen / Above Apps layer
                    if !hasModifiers {
                        self.gameModel.toggleOverlayLayerMode()
                        return true
                    }
                    return false
                case 35: // P: toggle click-through desktop
                    if !hasModifiers {
                        self.gameModel.toggleClickThrough()
                        return true
                    }
                    return false
                default:
                    return false
                }
            }
            return handled ? nil : event
        }

        keyUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyUp) { [weak self] event in
            let keyCode = event.keyCode
            let handled = MainActor.assumeIsolated {
                guard let self else { return false }
                switch keyCode {
                case 123, 0, 124, 2:
                    self.gameModel.setMoveInput(0)
                    return true
                default:
                    return false
                }
            }
            return handled ? nil : event
        }
    }

    private func installScreenChangeObserver() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, !self.gameModel.isPaused else { return }
                self.fitToMainScreenAboveDock()
            }
        }
    }
}
