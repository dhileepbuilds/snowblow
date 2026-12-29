import SwiftUI

private let giantHatColors: [Color] = [
    Color(red: 0.12, green: 0.16, blue: 0.23),
    Color(red: 0.19, green: 0.18, blue: 0.51),
    Color(red: 0.08, green: 0.33, blue: 0.18),
    Color(red: 0.30, green: 0.11, blue: 0.58),
    Color(red: 0.49, green: 0.18, blue: 0.07)
]

private let giantScarfColors: [Color] = [
    Color(red: 0.88, green: 0.24, blue: 0.24),
    Color(red: 0.15, green: 0.39, blue: 0.92),
    Color(red: 0.85, green: 0.47, blue: 0.02),
    Color(red: 0.02, green: 0.59, blue: 0.41),
    Color(red: 0.86, green: 0.15, blue: 0.47)
]

struct GameView: View {
    @ObservedObject var model: GameModel

    var body: some View {
        ZStack(alignment: .topLeading) {
            GeometryReader { geo in
                Canvas(opaque: false) { context, size in
                    drawWindAtmosphere(in: &context, size: size)
                    drawCompletedGiants(in: &context)
                    drawFallingSnow(in: &context)
                    drawDockSnowDrifts(in: &context)
                    drawActiveSnowGiant(in: &context)
                    drawAimPreview(in: &context)
                    drawTargets(in: &context)
                    drawVehicle(in: &context)
                    drawDeliveryClods(in: &context)
                    drawProjectiles(in: &context)
                    drawParticles(in: &context)
                    drawMuzzleFlashes(in: &context)
                    drawPopups(in: &context)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .local)
                        .onChanged { value in
                            if !model.isDragging { model.beginDrag(at: value.startLocation) }
                            model.updateDrag(at: value.location)
                        }
                        .onEnded { value in
                            model.endDrag(at: value.location)
                        }
                )
                .onAppear { model.updateCanvasSize(geo.size) }
                .onChange(of: geo.size) { _, newSize in
                    model.updateCanvasSize(newSize)
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 11) {
                    Text("Giants \(model.giantsBuilt)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .monospacedDigit()

                    Text("\(model.giantStageLabel) \(Int((model.giantProgress * 100).rounded()))%")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                        .monospacedDigit()

                    Text("Score \(model.score)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85))
                        .monospacedDigit()

                    Button("Gallery") { model.showGallery = true }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                    Button(model.weatherMode.label) { model.cycleWeatherMode() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                    Button(model.vehicleSkin.displayName) { model.cycleVehicleSkin() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                    Button("Add Snow") { model.dropSnowBurst() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                    Button(model.autoDrive ? "Auto-Scoop On" : "Manual Drive") { model.toggleAutoDrive() }
                        .buttonStyle(.borderedProminent)
                        .tint(model.autoDrive ? Color(red: 0.18, green: 0.49, blue: 0.9) : .gray)
                        .controlSize(.small)

                    Button(model.overlayLayerMode == .desktopScreen ? "Desktop" : "Above Apps") {
                        model.toggleOverlayLayerMode()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button(model.clickThrough ? "Pass-Through On" : "Interactive") {
                        model.toggleClickThrough()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button {
                        model.setPaused(true)
                    } label: {
                        Label("Pause", systemImage: "pause.fill")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("Pause and hide overlay (resume from the menu bar icon)")

                    Button("Reset") { model.resetGame() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color(red: 0.06, green: 0.1, blue: 0.18).opacity(0.66))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                Text("\(model.lastEventText) • ←/→ drive • B blizzard • V skin • G gallery • L layer • P click-through • ⌘⇧P pause")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.86))
                    .shadow(color: .black.opacity(0.75), radius: 2, y: 1)
                    .padding(.leading, 4)
            }
            .padding(.top, 16)
            .padding(.leading, 18)
        }
        .ignoresSafeArea()
        .background(Color.clear)
    }

    // MARK: - Weather Atmosphere

    private func drawWindAtmosphere(in context: inout GraphicsContext, size: CGSize) {
        guard model.weatherMode != .calm else { return }

        let hazeAlpha = model.weatherMode == .blizzard ? 0.20 : 0.08
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .radialGradient(
                Gradient(colors: [
                    Color.clear,
                    Color(red: 0.86, green: 0.92, blue: 1.0).opacity(hazeAlpha)
                ]),
                center: center,
                startRadius: min(size.width, size.height) * 0.28,
                endRadius: max(size.width, size.height) * 0.72
            )
        )

        let ribbonMult = model.weatherMode == .blizzard ? 1.0 : 0.45
        for r in model.windRibbons {
            var line = Path()
            line.move(to: CGPoint(x: r.x, y: r.y))
            line.addLine(to: CGPoint(x: r.x + r.len, y: r.y + r.len * 0.14))
            context.stroke(
                line,
                with: .linearGradient(
                    Gradient(colors: [
                        .clear,
                        Color(red: 0.92, green: 0.96, blue: 1.0).opacity(r.alpha * ribbonMult),
                        .clear
                    ]),
                    startPoint: CGPoint(x: r.x, y: r.y),
                    endPoint: CGPoint(x: r.x + r.len, y: r.y + r.len * 0.14)
                ),
                lineWidth: model.weatherMode == .blizzard ? 2.2 : 1.4
            )
        }
    }

    private func drawFallingSnow(in context: inout GraphicsContext) {
        let gusty = abs(model.currentWind) > 80
        for f in model.flakes {
            if gusty && f.radius > 1.7 {
                var streak = Path()
                streak.move(to: CGPoint(x: f.x - model.currentWind * 0.032, y: f.y - max(4, f.vy * 0.085)))
                streak.addLine(to: CGPoint(x: f.x, y: f.y))
                context.stroke(streak, with: .color(.white.opacity(min(0.95, f.opacity + 0.12))), lineWidth: max(1.2, f.radius * 0.72))
            } else {
                let rect = CGRect(x: f.x - f.radius, y: f.y - f.radius, width: f.radius * 2, height: f.radius * 2)
                context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(f.opacity)))
            }
        }
    }

    // MARK: - Measured-Width Dock Snow Drifts

    private func drawDockSnowDrifts(in context: inout GraphicsContext) {
        let bins = model.driftBins
        guard bins.count > 1 else { return }
        let left = model.dockLeft + 4
        let right = model.dockRight - 4
        let top = model.dockTopY
        let width = max(1, right - left)

        var path = Path()
        path.move(to: CGPoint(x: left, y: top + 2))
        for i in bins.indices {
            let px = left + ((CGFloat(i) + 0.5) / CGFloat(bins.count)) * width
            let py = top - bins[i]
            if i == 0 {
                path.addLine(to: CGPoint(x: left, y: top - bins[0] * 0.55))
            } else {
                let prevX = left + ((CGFloat(i) - 0.5) / CGFloat(bins.count)) * width
                let prevY = top - bins[i - 1]
                path.addQuadCurve(
                    to: CGPoint(x: (prevX + px) / 2, y: (prevY + py) / 2),
                    control: CGPoint(x: prevX, y: prevY)
                )
            }
        }
        path.addLine(to: CGPoint(x: right, y: top - (bins.last ?? 3) * 0.55))
        path.addLine(to: CGPoint(x: right, y: top + 2))
        path.closeSubpath()

        context.fill(
            path,
            with: .linearGradient(
                Gradient(colors: [
                    .white.opacity(0.98),
                    Color(red: 0.85, green: 0.92, blue: 0.99).opacity(0.94)
                ]),
                startPoint: CGPoint(x: 0, y: top - GameModel.maxDriftHeight),
                endPoint: CGPoint(x: 0, y: top + 2)
            )
        )
    }

    // MARK: - Snow Giants

    private func drawCompletedGiants(in context: inout GraphicsContext) {
        for g in model.completedGiants {
            let offset = 56 + CGFloat(g.slotIndex) * 76
            let gx = g.isLeftSide
                ? (model.dockLeft - offset)
                : (model.dockRight + offset)
            guard gx >= 36 && gx <= model.canvasSize.width - 36 else { continue }
            let hop = sin(g.hopProgress * .pi) * 18
            let swayAmp: Double = model.weatherMode == .blizzard ? 0.055 : (model.weatherMode == .flurry ? 0.032 : 0.02)
            let sway = sin(g.swayPhase) * swayAmp + Double(max(0, model.currentWind / 3200))
            let hat = giantHatColors[g.styleIndex % giantHatColors.count]
            let scarf = giantScarfColors[g.styleIndex % giantScarfColors.count]

            context.drawLayer { layer in
                layer.translateBy(x: gx, y: model.dockTopY - hop)
                layer.rotate(by: .radians(sway))
                layer.scaleBy(x: g.scale, y: g.scale)
                drawSnowGiantFigure(in: &layer, progress: 1.0, hatColor: hat, scarfColor: scarf)
            }
        }
    }

    private func drawActiveSnowGiant(in context: inout GraphicsContext) {
        let bounce = 1 + model.activeGiantPulse * 0.065
        let hat = giantHatColors[model.giantsBuilt % giantHatColors.count]
        let scarf = giantScarfColors[model.giantsBuilt % giantScarfColors.count]

        context.drawLayer { layer in
            layer.translateBy(x: model.giantBuildX, y: model.dockTopY)
            layer.scaleBy(x: bounce, y: 1 / sqrt(bounce))
            drawSnowGiantFigure(in: &layer, progress: min(1, model.giantProgress), hatColor: hat, scarfColor: scarf)
        }

        let pct = min(100, Int((model.giantProgress * 100).rounded()))
        let labelY = model.dockTopY - (model.giantProgress < 0.42 ? 56 : (model.giantProgress < 0.74 ? 94 : 138))
        let label = Text("\(pct)%")
            .font(.system(size: 10, weight: .semibold, design: .monospaced))
            .foregroundColor(.white.opacity(0.92))
        context.draw(label, at: CGPoint(x: model.giantBuildX, y: max(20, labelY)))
    }

    private func drawSnowGiantFigure(in context: inout GraphicsContext, progress: CGFloat, hatColor: Color, scarfColor: Color) {
        context.fill(
            Path(ellipseIn: CGRect(x: -(24 + progress * 10), y: -3, width: (24 + progress * 10) * 2, height: 8)),
            with: .color(.black.opacity(0.28))
        )

        let baseP = min(1, progress / 0.42)
        guard baseP > 0.01 else { return }
        let baseR = 8 + baseP * 20
        let baseY = -baseR + 2
        drawShadedBall(in: &context, center: CGPoint(x: 0, y: baseY), radius: baseR)

        if progress > 0.42 {
            let torsoP = min(1, (progress - 0.42) / 0.32)
            let torsoR = 5 + torsoP * 16
            let torsoY = baseY - baseR * 0.78 - torsoR * 0.68
            drawShadedBall(in: &context, center: CGPoint(x: 0, y: torsoY), radius: torsoR)

            if torsoP > 0.45 {
                let armScale = min(1, (torsoP - 0.45) / 0.55)
                var arms = Path()
                arms.move(to: CGPoint(x: -torsoR + 3, y: torsoY))
                arms.addLine(to: CGPoint(x: -torsoR - 20 * armScale, y: torsoY - 12 * armScale))
                arms.move(to: CGPoint(x: torsoR - 3, y: torsoY))
                arms.addLine(to: CGPoint(x: torsoR + 20 * armScale, y: torsoY - 14 * armScale))
                context.stroke(arms, with: .color(Color(red: 0.42, green: 0.26, blue: 0.15)), lineWidth: 3)
            }

            if torsoP > 0.6 {
                drawCircle(in: &context, center: CGPoint(x: 0, y: torsoY - 5), radius: 2.2, color: Color(red: 0.12, green: 0.16, blue: 0.22))
                drawCircle(in: &context, center: CGPoint(x: 0, y: torsoY + 3), radius: 2.2, color: Color(red: 0.12, green: 0.16, blue: 0.22))
                drawCircle(in: &context, center: CGPoint(x: 0, y: torsoY + 11), radius: 2.2, color: Color(red: 0.12, green: 0.16, blue: 0.22))
            }

            if progress > 0.74 {
                let headP = min(1, (progress - 0.74) / 0.26)
                let headR = 4 + headP * 12.5
                let headY = torsoY - torsoR * 0.78 - headR * 0.72

                if headP > 0.25 {
                    context.fill(Path(roundedRect: CGRect(x: -headR * 0.95, y: headY + headR * 0.65, width: headR * 1.9, height: 6.5), cornerRadius: 3), with: .color(scarfColor))
                    context.fill(Path(roundedRect: CGRect(x: headR * 0.35, y: headY + headR * 0.9, width: 6, height: 13 * headP), cornerRadius: 2.5), with: .color(scarfColor))
                }

                drawShadedBall(in: &context, center: CGPoint(x: 0, y: headY), radius: headR)

                if headP > 0.55 {
                    drawCircle(in: &context, center: CGPoint(x: -5, y: headY - 3), radius: 2.1, color: .black)
                    drawCircle(in: &context, center: CGPoint(x: 5, y: headY - 3), radius: 2.1, color: .black)
                    var nose = Path()
                    nose.move(to: CGPoint(x: 0, y: headY + 0.5))
                    nose.addLine(to: CGPoint(x: 13 * headP, y: headY + 3))
                    nose.addLine(to: CGPoint(x: 0, y: headY + 5))
                    nose.closeSubpath()
                    context.fill(nose, with: .color(.orange))
                }

                if headP > 0.8 {
                    let lift = (1 - headP) * 18
                    context.fill(Path(roundedRect: CGRect(x: -16, y: headY - headR - 1 - lift, width: 32, height: 4.5), cornerRadius: 2), with: .color(hatColor))
                    context.fill(Path(roundedRect: CGRect(x: -10, y: headY - headR - 18 - lift, width: 20, height: 18), cornerRadius: 2.5), with: .color(hatColor))
                    context.fill(Path(CGRect(x: -10, y: headY - headR - 6 - lift, width: 20, height: 3.2)), with: .color(scarfColor))
                }
            }
        }
    }

    // MARK: - Full Detailed Snowcat Vehicle with Skins

    private func drawVehicle(in context: inout GraphicsContext) {
        let skin = model.vehicleSkin
        let bounceY = model.vehicleBounce * 3.0

        context.drawLayer { layer in
            layer.translateBy(x: model.vehicleX, y: model.dockTopY)

            // Ground shadow
            layer.fill(Path(ellipseIn: CGRect(x: -42, y: -3, width: 84, height: 8)), with: .color(.black.opacity(0.35)))

            layer.scaleBy(x: model.vehicleFacing, y: 1)

            // Body/cab layer reacts with subtle suspension squash when shooting
            layer.drawLayer { body in
                body.translateBy(x: 0, y: bounceY)

                // Headlight cone
                var beam = Path()
                beam.move(to: CGPoint(x: 32, y: -21))
                beam.addLine(to: CGPoint(x: 122, y: -28))
                beam.addLine(to: CGPoint(x: 122, y: 2))
                beam.addLine(to: CGPoint(x: 32, y: -13))
                beam.closeSubpath()
                body.fill(
                    beam,
                    with: .linearGradient(
                        Gradient(colors: [Color(red: 1.0, green: 0.94, blue: 0.72).opacity(0.34), .clear]),
                        startPoint: CGPoint(x: 34, y: -18),
                        endPoint: CGPoint(x: 122, y: -6)
                    )
                )

                // Carried little snow load sitting inside the front scoop
                if model.carrySnow > 0.04 {
                    let moundR = 4 + min(1, model.carrySnow) * 8.5
                    drawShadedBall(in: &body, center: CGPoint(x: 37, y: -10 - moundR * 0.45), radius: moundR)
                }

                // Curved steel snowplow scoop + safety tip
                var plow = Path()
                plow.move(to: CGPoint(x: 32, y: -14))
                plow.addLine(to: CGPoint(x: 44, y: -2))
                plow.addQuadCurve(to: CGPoint(x: 47, y: -8), control: CGPoint(x: 49, y: -1))
                plow.addQuadCurve(to: CGPoint(x: 36, y: -22), control: CGPoint(x: 44, y: -18))
                plow.closeSubpath()
                body.fill(plow, with: .color(Color(white: 0.82)))
                body.stroke(plow, with: .color(Color(red: 0.39, green: 0.45, blue: 0.55)), lineWidth: 1.2)
                body.fill(Path(CGRect(x: 43, y: -5, width: 4, height: 3)), with: .color(skin.beaconColor))

                // Rear flatbed
                body.fill(Path(roundedRect: CGRect(x: -36, y: -18, width: 38, height: 6), cornerRadius: 2), with: .color(Color(red: 0.20, green: 0.25, blue: 0.33)))

                // Stacked throwable snowballs pyramid on rear bed
                let stack: [CGPoint] = [
                    CGPoint(x: -26, y: -22), CGPoint(x: -14, y: -22), CGPoint(x: -2, y: -22),
                    CGPoint(x: -20, y: -31), CGPoint(x: -8, y: -31), CGPoint(x: -14, y: -40)
                ]
                for bp in stack.prefix(model.packedSnowballs) {
                    drawShadedBall(in: &body, center: bp, radius: 5.5)
                }

                // Chassis & cab using active VehicleSkin colors
                body.fill(Path(roundedRect: CGRect(x: -34, y: -18, width: 67, height: 11), cornerRadius: 3), with: .color(skin.bodyColor))
                var cab = Path()
                cab.move(to: CGPoint(x: 0, y: -18))
                cab.addLine(to: CGPoint(x: 0, y: -35))
                cab.addLine(to: CGPoint(x: 20, y: -35))
                cab.addLine(to: CGPoint(x: 31, y: -24))
                cab.addLine(to: CGPoint(x: 31, y: -18))
                cab.closeSubpath()
                body.fill(cab, with: .color(skin.cabColor))

                // Accent stripe
                body.fill(Path(CGRect(x: 0, y: -20, width: 31, height: 2.3)), with: .color(skin.stripeColor))

                // Tinted windshield
                var glass = Path()
                glass.move(to: CGPoint(x: 14, y: -32))
                glass.addLine(to: CGPoint(x: 19, y: -32))
                glass.addLine(to: CGPoint(x: 28, y: -24))
                glass.addLine(to: CGPoint(x: 14, y: -24))
                glass.closeSubpath()
                body.fill(glass, with: .color(skin.windshieldColor))

                // Side scoop fill progress meter
                body.fill(Path(roundedRect: CGRect(x: -24, y: -15, width: 22, height: 5), cornerRadius: 2), with: .color(Color(red: 0.12, green: 0.16, blue: 0.23)))
                let fill = min(1, model.carrySnow / 0.48)
                if fill > 0.03 {
                    body.fill(Path(roundedRect: CGRect(x: -23, y: -14, width: max(2, 20 * fill), height: 3), cornerRadius: 1.5), with: .color(.white))
                }

                // Headlight
                drawCircle(in: &body, center: CGPoint(x: 31, y: -19), radius: 2.4, color: Color(red: 1.0, green: 0.94, blue: 0.54))

                // Roof turret pedestal mount
                body.fill(Path(roundedRect: CGRect(x: 3, y: -39, width: 14, height: 5), cornerRadius: 2), with: .color(Color(red: 0.12, green: 0.16, blue: 0.23)))
            }

            // Rubber caterpillar tread track (stays firmly planted on the Dock edge)
            let tread = Path(roundedRect: CGRect(x: -36, y: -11, width: 68, height: 12), cornerRadius: 6)
            layer.fill(tread, with: .color(Color(white: 0.09)))
            layer.stroke(tread, with: .color(Color(white: 0.25)), lineWidth: 1.4)

            // 4 rotating silver bogie wheels with spokes
            for i in 0..<4 {
                let wx = -27 + CGFloat(i) * 16.5
                layer.drawLayer { wheel in
                    wheel.translateBy(x: wx, y: -5)
                    wheel.rotate(by: .radians(Double(model.wheelAngle)))
                    wheel.fill(Path(ellipseIn: CGRect(x: -3.8, y: -3.8, width: 7.6, height: 7.6)), with: .color(Color(white: 0.80)))
                    var spoke = Path()
                    spoke.move(to: CGPoint(x: -2.8, y: 0))
                    spoke.addLine(to: CGPoint(x: 2.8, y: 0))
                    wheel.stroke(spoke, with: .color(Color(white: 0.28)), lineWidth: 1.1)
                }
            }
        }

        // Rotating roof-mounted snow cannon turret drawn in unflipped world coordinates for 360° alignment
        let pivot = model.turretPivot
        let recoil = model.turretRecoil * 7.0
        let barrelLen = GameModel.turretBarrelLength
        context.drawLayer { turret in
            turret.translateBy(x: pivot.x, y: pivot.y)
            turret.rotate(by: .radians(Double(model.effectiveAimAngle)))

            // Main barrel housing with recoil slide
            let barrelRect = CGRect(x: -5 - recoil, y: -4.2, width: barrelLen + 4, height: 8.4)
            let barrelPath = Path(roundedRect: barrelRect, cornerRadius: 2.2)
            turret.fill(
                barrelPath,
                with: .linearGradient(
                    Gradient(colors: [Color(white: 0.42), Color(white: 0.72), Color(white: 0.28)]),
                    startPoint: CGPoint(x: 0, y: -4.5),
                    endPoint: CGPoint(x: 0, y: 4.5)
                )
            )
            turret.stroke(barrelPath, with: .color(Color(white: 0.14)), lineWidth: 1.0)

            // Skin accent collar band near muzzle
            turret.fill(Path(CGRect(x: barrelLen - 9 - recoil, y: -4.6, width: 3.6, height: 9.2)), with: .color(skin.beaconColor))

            // Flared muzzle lip
            let lipRect = CGRect(x: barrelLen - 3 - recoil, y: -5.6, width: 4.4, height: 11.2)
            turret.fill(Path(roundedRect: lipRect, cornerRadius: 1.4), with: .color(Color(red: 0.14, green: 0.18, blue: 0.24)))
            turret.stroke(Path(roundedRect: lipRect, cornerRadius: 1.4), with: .color(Color(white: 0.72).opacity(0.65)), lineWidth: 0.8)

            // Pivot hinge cap
            drawCircle(in: &turret, center: .zero, radius: 5.5, color: Color(red: 0.14, green: 0.18, blue: 0.24))
            drawCircle(in: &turret, center: .zero, radius: 3.2, color: skin.beaconColor)
            drawCircle(in: &turret, center: CGPoint(x: -1, y: -1), radius: 1.1, color: .white.opacity(0.65))
        }
    }

    // MARK: - Aim, Targets, Projectiles

    private func drawAimPreview(in context: inout GraphicsContext) {
        let pts = model.predictedTrajectoryPoints()
        if !pts.isEmpty {
            let muzzle = model.launcherOrigin
            drawCircle(in: &context, center: muzzle, radius: 6.5, color: Color(red: 0.68, green: 0.92, blue: 1.0).opacity(model.isDragging ? 0.35 : 0.22))
            drawCircle(in: &context, center: muzzle, radius: 2.6, color: .white.opacity(model.isDragging ? 0.95 : 0.7))
        }

        for (i, pt) in pts.enumerated() {
            let fade = 1.0 - Double(i) / Double(max(pts.count, 1))
            let r: CGFloat = 1.9 + CGFloat(fade) * 2.2
            context.fill(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)), with: .color(.white.opacity(fade * (model.isDragging ? 0.82 : 0.45))))
        }

        if model.isDragging {
            let dx = model.dragCurrent.x - model.dragStart.x
            let dy = model.dragCurrent.y - model.dragStart.y
            let d = hypot(dx, dy)
            if d >= 10 {
                let cap = min(d, 72)
                var band = Path()
                band.move(to: model.launcherOrigin)
                band.addLine(to: CGPoint(x: model.launcherOrigin.x + (dx / d) * cap, y: model.launcherOrigin.y + (dy / d) * cap))
                context.stroke(band, with: .color(Color(red: 1.0, green: 0.78, blue: 0.36).opacity(0.85)), lineWidth: 2.4)
            }
        }
    }

    private func drawTargets(in context: inout GraphicsContext) {
        for t in model.targets {
            let r = t.radius * t.popScale
            let c = CGPoint(x: t.center.x, y: t.center.y + sin(t.bobPhase) * 4)
            guard r > 0.6 else { continue }

            drawCircle(in: &context, center: c, radius: r + 5, color: .white.opacity(0.14))

            switch t.style {
            case .bullseye:
                drawCircle(in: &context, center: c, radius: r, color: Color(red: 0.88, green: 0.24, blue: 0.24))
                drawCircle(in: &context, center: c, radius: r * 0.68, color: .white)
                drawCircle(in: &context, center: c, radius: r * 0.38, color: Color(red: 0.88, green: 0.24, blue: 0.24))
                drawCircle(in: &context, center: c, radius: r * 0.16, color: Color(red: 1.0, green: 0.84, blue: 0.28))
            case .snowman:
                drawCircle(in: &context, center: CGPoint(x: c.x, y: c.y + r * 0.28), radius: r * 0.78, color: .white)
                let head = CGPoint(x: c.x, y: c.y - r * 0.42)
                drawCircle(in: &context, center: head, radius: r * 0.52, color: .white)
                context.fill(Path(roundedRect: CGRect(x: c.x - r * 0.48, y: c.y - r * 0.12, width: r * 0.96, height: r * 0.24), cornerRadius: 3), with: .color(Color(red: 0.86, green: 0.24, blue: 0.26)))
                drawCircle(in: &context, center: CGPoint(x: c.x - r * 0.16, y: head.y - r * 0.08), radius: max(1.5, r * 0.09), color: .black)
                drawCircle(in: &context, center: CGPoint(x: c.x + r * 0.16, y: head.y - r * 0.08), radius: max(1.5, r * 0.09), color: .black)
                var nose = Path()
                nose.move(to: CGPoint(x: c.x, y: head.y + r * 0.04))
                nose.addLine(to: CGPoint(x: c.x + r * 0.44, y: head.y + r * 0.14))
                nose.addLine(to: CGPoint(x: c.x, y: head.y + r * 0.2))
                nose.closeSubpath()
                context.fill(nose, with: .color(.orange))
            case .pineOrnament:
                drawCircle(in: &context, center: c, radius: r * 0.95, color: Color(red: 0.18, green: 0.62, blue: 0.48))
                drawCircle(in: &context, center: c, radius: r * 0.66, color: Color(red: 0.94, green: 0.78, blue: 0.28))
                drawCircle(in: &context, center: c, radius: r * 0.36, color: Color(red: 0.88, green: 0.26, blue: 0.28))
                context.fill(Path(roundedRect: CGRect(x: c.x - r * 0.26, y: c.y - r * 1.15, width: r * 0.52, height: r * 0.28), cornerRadius: 2), with: .color(Color(red: 0.92, green: 0.82, blue: 0.42)))
            }
        }
    }

    private func drawDeliveryClods(in context: inout GraphicsContext) {
        for c in model.deliveryClods {
            drawShadedBall(in: &context, center: c.position, radius: c.radius)
        }
    }

    private func drawProjectiles(in context: inout GraphicsContext) {
        let r = GameModel.snowballRadius
        for p in model.projectiles {
            for (idx, pt) in p.trail.enumerated() {
                let progress = Double(idx) / Double(max(p.trail.count, 1))
                drawCircle(in: &context, center: pt, radius: r * CGFloat(0.22 + 0.52 * progress), color: .white.opacity(progress * 0.36))
            }
            drawShadedBall(in: &context, center: p.position, radius: r)
        }
    }

    private func drawParticles(in context: inout GraphicsContext) {
        for p in model.particles {
            drawCircle(in: &context, center: p.position, radius: p.radius, color: p.isAccent ? Color(red: 1.0, green: 0.83, blue: 0.32).opacity(p.alpha) : .white.opacity(p.alpha))
        }
    }

    private func drawMuzzleFlashes(in context: inout GraphicsContext) {
        for flash in model.muzzleFlashes {
            let progress = flash.life / flash.maxLife
            let fade = max(0, 1 - progress)

            // Expanding icy shockwave ring drifting forward along the barrel axis
            let ringDist = CGFloat(progress) * 20
            let ringRadius: CGFloat = 5 + CGFloat(progress) * 22
            let ringCenter = CGPoint(
                x: flash.position.x + cos(flash.angle) * ringDist,
                y: flash.position.y + sin(flash.angle) * ringDist
            )
            let ringRect = CGRect(
                x: ringCenter.x - ringRadius,
                y: ringCenter.y - ringRadius,
                width: ringRadius * 2,
                height: ringRadius * 2
            )
            context.stroke(
                Path(ellipseIn: ringRect),
                with: .color(Color(red: 0.72, green: 0.94, blue: 1.0).opacity(fade * 0.85)),
                lineWidth: max(0.8, 3.2 * CGFloat(fade))
            )

            // Bright directional muzzle flare cone during the first ~45% of flash lifetime
            if progress < 0.45 {
                let flareFade = 1 - progress / 0.45
                context.drawLayer { layer in
                    layer.translateBy(x: flash.position.x, y: flash.position.y)
                    layer.rotate(by: .radians(Double(flash.angle)))

                    var cone = Path()
                    cone.move(to: .zero)
                    cone.addLine(to: CGPoint(x: 24 * flareFade + 8, y: -(9 * flareFade + 4)))
                    cone.addLine(to: CGPoint(x: 16 * flareFade + 6, y: 0))
                    cone.addLine(to: CGPoint(x: 24 * flareFade + 8, y: 9 * flareFade + 4))
                    cone.closeSubpath()
                    layer.fill(
                        cone,
                        with: .linearGradient(
                            Gradient(colors: [
                                .white.opacity(flareFade * 0.95),
                                Color(red: 1.0, green: 0.88, blue: 0.56).opacity(flareFade * 0.72),
                                .clear
                            ]),
                            startPoint: .zero,
                            endPoint: CGPoint(x: 28, y: 0)
                        )
                    )

                    drawCircle(in: &layer, center: .zero, radius: CGFloat(7 * flareFade + 3), color: .white.opacity(flareFade * 0.92))
                }
            }
        }
    }

    private func drawPopups(in context: inout GraphicsContext) {
        for pop in model.popups {
            context.draw(
                Text(pop.text).font(.system(size: 13, weight: .bold, design: .rounded)).foregroundColor(Color(red: 1.0, green: 0.92, blue: 0.5).opacity(pop.alpha)),
                at: pop.position
            )
        }
    }

    private func drawShadedBall(in context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        guard radius > 0 else { return }
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.fill(
            Path(ellipseIn: rect),
            with: .radialGradient(
                Gradient(colors: [.white, Color(red: 0.93, green: 0.96, blue: 0.99), Color(red: 0.76, green: 0.85, blue: 0.94)]),
                center: CGPoint(x: center.x - radius * 0.32, y: center.y - radius * 0.32),
                startRadius: radius * 0.12,
                endRadius: radius
            )
        )
        context.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.6)), lineWidth: 0.8)
    }

    private func drawCircle(in context: inout GraphicsContext, center: CGPoint, radius: CGFloat, color: Color) {
        guard radius > 0 else { return }
        context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)), with: .color(color))
    }
}

// MARK: - Native SwiftUI Gallery Sheet

struct SnowGiantGallerySheet: View {
    @ObservedObject var model: GameModel
    @State private var selectedTab: Int = 0

    var body: some View {
        let total = model.giantHistory.count
        let totalScoops = model.giantHistory.reduce(0) { $0 + $1.scoopsDelivered } + model.currentScoops
        let fastest = model.giantHistory.map(\.buildTimeSeconds).min()
        let tallest = model.giantHistory.map(\.heightMeters).max()

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Snow Giants Gallery")
                        .font(.title2.weight(.semibold))
                    Text("\(total) built • \(totalScoops) scoops delivered")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Picker("", selection: $selectedTab) {
                    Text("All Giants").tag(0)
                    Text("Badges").tag(1)
                }
                .pickerStyle(.segmented)
                .frame(width: 190)

                Button("Done") { model.showGallery = false }
                    .keyboardShortcut(.cancelAction)
            }

            HStack(spacing: 28) {
                statBox("Giants Built", "\(total)")
                statBox("Snow Scoops", "\(totalScoops)")
                statBox("Fastest Build", fastest.map { "\($0)s" } ?? "—")
                statBox("Tallest Giant", tallest.map { String(format: "%.1fm", $0) } ?? "—")
            }

            Divider()

            ScrollView {
                if selectedTab == 0 {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 12)], spacing: 12) {
                        ForEach(model.giantHistory.reversed()) { giant in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(giant.badgeTitle)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.orange)
                                Text(giant.name)
                                    .font(.headline)
                                Text("Height \(String(format: "%.1fm", giant.heightMeters)) • \(giant.scoopsDelivered) scoops")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("Time \(giant.buildTimeSeconds)s • Hits \(giant.hitsDuringBuild)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.primary.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                } else {
                    let badges: [(String, String, Bool)] = [
                        ("First Giant", "Finish your very first Snow Giant.", total >= 1),
                        ("Snow Squad", "Build 3 completed Snow Giants.", total >= 3),
                        ("Rapid Sculptor", "Finish a giant in 30 seconds or less.", (fastest ?? 999) <= 30),
                        ("Sharp Thrower", "Land 3 snowball target hits.", model.hitsCount >= 3),
                        ("High Roller", "Build a giant using 14+ snow deliveries.", (model.giantHistory.map(\.scoopsDelivered).max() ?? 0) >= 14),
                        ("Giant Collector", "Build 5 towering Snow Giants.", total >= 5)
                    ]
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 12)], spacing: 12) {
                        ForEach(badges, id: \.0) { title, desc, earned in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(title).font(.headline)
                                    Spacer()
                                    Text(earned ? "Earned" : "Locked")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(earned ? .orange : .secondary)
                                }
                                Text(desc).font(.caption).foregroundStyle(.secondary)
                            }
                            .padding(12)
                            .background(earned ? Color.orange.opacity(0.12) : Color.primary.opacity(0.04))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                }
            }

            HStack {
                Text("Saved locally via UserDefaults")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                if !model.giantHistory.isEmpty {
                    Button("Clear Gallery", role: .destructive) {
                        model.clearGallery()
                    }
                }
            }
        }
        .padding(20)
        .frame(width: 680, height: 460)
    }

    private func statBox(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.title3.weight(.semibold).monospacedDigit())
        }
    }
}
