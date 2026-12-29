import AppKit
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
    private var cancellables: Set<AnyCancellable> = []
    private var galleryWindow: NSWindow?

    init(gameModel: GameModel) {
        self.gameModel = gameModel

        let window = OverlayWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1280, height: 720),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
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

        print(
            String(
                format: "[SnowballScreenGame] screen.frame=%@ visibleFrame=%@ dockInset=%.1fpt mode=%@ clickThrough=%d level=%ld",
                NSStringFromRect(screen.frame),
                NSStringFromRect(screen.visibleFrame),
                layout.dockTopClearance,
                gameModel.overlayLayerMode.rawValue,
                gameModel.clickThrough ? 1 : 0,
                window.level.rawValue
            )
        )
    }

    func showAndFocus() {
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
                guard let self else { return false }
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
                self?.fitToMainScreenAboveDock()
            }
        }
    }
}
