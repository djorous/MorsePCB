import SwiftUI
import UIKit

struct KeyPadTouchOverlay: UIViewRepresentable {
    let onDown: () -> Void
    let onUp: () -> Void

    func makeUIView(context: Context) -> TouchPadView {
        let view = TouchPadView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = false
        view.onDown = onDown
        view.onUp = onUp
        return view
    }

    func updateUIView(_ uiView: TouchPadView, context: Context) {
        uiView.onDown = onDown
        uiView.onUp = onUp
    }

    final class TouchPadView: UIView {
        var onDown: (() -> Void)?
        var onUp: (() -> Void)?

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            super.touchesBegan(touches, with: event)
            onDown?()
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            super.touchesEnded(touches, with: event)
            onUp?()
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            super.touchesCancelled(touches, with: event)
            onUp?()
        }
    }
}

struct PCBBoardView: View {
    @ObservedObject var viewModel: MorseViewModel

    private let traceColor = Color(hex: 0x8A8F96)
    private let silkColor = Color(hex: 0x9BA0A8)
    private let brightSilkColor = Color(hex: 0xE4E7EC)
    private let ledOffFill = Color(hex: 0x242830)
    private let ledGreen = Color(hex: 0x00FF41)
    private let ledVisitedFill = Color(hex: 0x0D4A1C)
    private let ledVisitedStroke = Color(hex: 0x00CC33)
    private let ledRed = Color(hex: 0xFF3B30)

    var body: some View {
        GeometryReader { geo in
            let scale = min(
                geo.size.width / MorseBoardData.logicalWidth,
                geo.size.height / MorseBoardData.logicalHeight
            )
            let boardW = MorseBoardData.logicalWidth * scale
            let boardH = MorseBoardData.logicalHeight * scale
            let isListenMode = viewModel.mode == .listen
            let activeKochSet = Set(viewModel.activeKochLetters)
            let visibleNodes: [MorseNode] = isListenMode
                ? MorseBoardData.nodes.filter { activeKochSet.contains($0.letter) }
                : MorseBoardData.nodes
            let visibleTraces: Set<String> = isListenMode
                ? MorseBoardData.requiredTraceCodes(forLetters: activeKochSet)
                : Set(MorseBoardData.nodes.map { $0.id })

            ZStack(alignment: .topLeading) {
                // Outer metallic rim
                RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xD8CCC0), Color(hex: 0x8F8377), Color(hex: 0xC9BCB0)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 352 * scale, height: 532 * scale)
                    .position(x: 180 * scale, y: 270 * scale)

                // Inner matte black PCB
                RoundedRectangle(cornerRadius: 17 * scale, style: .continuous)
                    .fill(Color(hex: 0x0B0C0E))
                    .overlay(
                        RoundedRectangle(cornerRadius: 17 * scale, style: .continuous)
                            .stroke(Color(hex: 0x45413D), lineWidth: 1.2 * scale)
                    )
                    .frame(width: 340 * scale, height: 520 * scale)
                    .position(x: 180 * scale, y: 270 * scale)

                // Lanyard cutout top right
                Circle()
                    .fill(Color(hex: 0x0E1014))
                    .overlay(
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [Color(hex: 0xD8CCC0), Color(hex: 0x8F8377)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 2.5 * scale
                            )
                    )
                    .frame(width: 24 * scale, height: 24 * scale)
                    .position(x: 324 * scale, y: 36 * scale)

                // Silkscreen headers
                Text("MORSE")
                    .font(.system(size: 23 * scale, weight: .regular))
                    .tracking(1.4 * scale)
                    .foregroundColor(silkColor)
                    .position(x: 72 * scale, y: 40 * scale)

                Text("CODE")
                    .font(.system(size: 23 * scale, weight: .regular))
                    .tracking(1.4 * scale)
                    .foregroundColor(silkColor)
                    .position(x: 256 * scale, y: 40 * scale)

                // Antenna & Traces
                Canvas { context, _ in
                    var antenna = Path()
                    antenna.move(to: CGPoint(x: 170 * scale, y: 40 * scale))
                    antenna.addLine(to: CGPoint(x: 192 * scale, y: 40 * scale))
                    antenna.addLine(to: CGPoint(x: 181 * scale, y: 56 * scale))
                    antenna.closeSubpath()
                    antenna.move(to: CGPoint(x: 181 * scale, y: 40 * scale))
                    antenna.addLine(to: CGPoint(x: 181 * scale, y: 86 * scale))
                    context.stroke(
                        antenna,
                        with: .color(silkColor),
                        style: StrokeStyle(lineWidth: 2.2 * scale, lineCap: .round, lineJoin: .round)
                    )

                    let activeSet = viewModel.activePrefixes

                    for node in MorseBoardData.nodes {
                        guard visibleTraces.contains(node.id) else { continue }

                        let parentPt: CGPoint
                        if let parent = MorseBoardData.nodeByCode[node.parentCode] {
                            parentPt = CGPoint(x: parent.x * scale, y: parent.y * scale)
                        } else {
                            parentPt = CGPoint(
                                x: MorseBoardData.antennaPoint.x * scale,
                                y: MorseBoardData.antennaPoint.y * scale
                            )
                        }
                        let endPt = CGPoint(x: node.x * scale, y: node.y * scale)

                        var line = Path()
                        line.move(to: parentPt)
                        line.addLine(to: endPt)

                        let isError = viewModel.errorPath == node.id
                        let isActive = activeSet.contains(node.id)
                        let isFadedMastery = !isListenMode && viewModel.autoFadeMastery && viewModel.isLetterMastered(node.letter)

                        let baseTrace = (viewModel.isBlindMode || isFadedMastery) ? traceColor.opacity(0.20) : traceColor
                        let color: Color = isError ? ledRed : (isActive ? ledGreen : baseTrace)
                        let width: CGFloat = (isActive || isError ? 2.8 : 2.2) * scale

                        if isActive || isError {
                            context.drawLayer { layer in
                                layer.addFilter(.shadow(color: color.opacity(0.8), radius: 4 * scale))
                                layer.stroke(
                                    line,
                                    with: .color(color),
                                    style: StrokeStyle(lineWidth: width, lineCap: .round)
                                )
                            }
                        } else {
                            context.stroke(
                                line,
                                with: .color(color),
                                style: StrokeStyle(lineWidth: width, lineCap: .round)
                            )
                        }
                    }
                }
                .allowsHitTesting(false)

                // Interactive LED Nodes + Labels (locked letters completely omitted in Listen mode)
                ForEach(visibleNodes) { node in
                    let isActive = viewModel.currentPath == node.id
                    let isVisited = !isActive && viewModel.activePrefixes.contains(node.id)
                    let isError = viewModel.errorPath == node.id
                    // Never fade unlocked Koch buttons in Listen mode
                    let isFadedMastery = !isListenMode && viewModel.autoFadeMastery && viewModel.isLetterMastered(node.letter) && !isActive && !isError

                    let fillColor: Color = {
                        if isError { return ledRed }
                        if isActive { return ledGreen }
                        if isVisited { return ledVisitedFill }
                        return ledOffFill
                    }()

                    let strokeColor: Color = {
                        if isError { return Color(hex: 0xFFC2BE) }
                        if isActive { return Color(hex: 0xBAFFC9) }
                        if isVisited { return ledVisitedStroke }
                        if isFadedMastery { return traceColor.opacity(0.25) }
                        return isListenMode ? Color(hex: 0xCFD4DC) : traceColor
                    }()

                    Group {
                        switch node.type {
                        case .circle:
                            Circle()
                                .fill(fillColor)
                                .overlay(Circle().stroke(strokeColor, lineWidth: 1.8 * scale))
                                .frame(width: 22 * scale, height: 22 * scale)
                        case .horizontalRect:
                            RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
                                .fill(fillColor)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
                                        .stroke(strokeColor, lineWidth: 1.8 * scale)
                                )
                                .frame(width: 30 * scale, height: 13 * scale)
                        case .verticalRect:
                            RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
                                .fill(fillColor)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
                                        .stroke(strokeColor, lineWidth: 1.8 * scale)
                                )
                                .frame(width: 13 * scale, height: 30 * scale)
                        }
                    }
                    .opacity(isFadedMastery ? 0.28 : 1.0)
                    .shadow(
                        color: isError ? ledRed.opacity(0.9) : (isActive ? ledGreen.opacity(0.95) : .clear),
                        radius: (isActive || isError) ? 8 * scale : 0
                    )
                    .contentShape(Rectangle().inset(by: -9 * scale))
                    .position(x: node.x * scale, y: node.y * scale)
                    .onTapGesture {
                        viewModel.handleBoardNodeTap(node: node)
                    }

                    let labelOpacity: Double = {
                        if isActive { return 1.0 }
                        if viewModel.isBlindMode {
                            return isListenMode ? 0.30 : 0.0
                        }
                        if isFadedMastery {
                            return 0.15
                        }
                        return 1.0
                    }()

                    Text(node.letter)
                        .font(.system(size: 16 * scale, weight: (isActive || isListenMode) ? .bold : .medium))
                        .foregroundColor(isActive ? .white : (isListenMode ? brightSilkColor : silkColor))
                        .opacity(labelOpacity)
                        .position(x: node.lx * scale, y: node.ly * scale)
                        .allowsHitTesting(false)
                }

                // Bottom Capacitive Keyer Pad (or Replay Button in Listen mode)
                ZStack {
                    RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                        .fill(viewModel.isPressing ? Color(hex: 0x15281A) : Color(hex: 0x121419))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                                .stroke(
                                    viewModel.isPressing ? ledGreen : Color(hex: 0x2C313B),
                                    lineWidth: 1.5 * scale
                                )
                        )

                    if isListenMode {
                        VStack(spacing: 4 * scale) {
                            Text("TAP TO REPLAY SOUND")
                                .font(.system(size: 13 * scale, weight: .semibold))
                                .tracking(1.6 * scale)
                                .foregroundColor(ledGreen)
                            Text("Tap the matching LED above")
                                .font(.system(size: 11 * scale))
                                .foregroundColor(Color(hex: 0x6C7380))
                        }
                        .allowsHitTesting(false)
                    } else {
                        VStack(spacing: 12 * scale) {
                            Text(viewModel.drillGameOver ? "TAP TO START NEW RUN" : "TAP / HOLD TO KEY")
                                .font(.system(size: 12 * scale, weight: .semibold))
                                .tracking(1.6 * scale)
                                .foregroundColor(viewModel.isPressing ? ledGreen : Color(hex: 0x6C7380))

                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4 * scale)
                                    .fill(Color(hex: 0x1C2028))
                                    .frame(width: 220 * scale, height: 8 * scale)

                                RoundedRectangle(cornerRadius: 4 * scale)
                                    .fill(ledGreen)
                                    .frame(width: max(0, CGFloat(viewModel.holdProgress) * 220 * scale), height: 8 * scale)

                                Rectangle()
                                    .fill(Color(hex: 0x6E7685))
                                    .frame(width: 1.5 * scale, height: 14 * scale)
                                    .offset(x: 110 * scale - 0.75 * scale)
                            }
                        }
                        .allowsHitTesting(false)
                    }

                    KeyPadTouchOverlay(
                        onDown: { viewModel.startKey() },
                        onUp: { viewModel.endKey() }
                    )
                }
                .frame(width: 300 * scale, height: 84 * scale)
                .position(x: 180 * scale, y: 470 * scale)
            }
            .frame(width: boardW, height: boardH)
            .shadow(color: .black.opacity(0.65), radius: 18, x: 0, y: 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .aspectRatio(MorseBoardData.logicalWidth / MorseBoardData.logicalHeight, contentMode: .fit)
    }
}
