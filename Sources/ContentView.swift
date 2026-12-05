import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = MorseViewModel()
    @State private var showSettings = false

    private let bg = Color(hex: 0x0E1014)
    private let panelBg = Color(hex: 0x161920)
    private let panelBorder = Color(hex: 0x2A2F3A)
    private let muted = Color(hex: 0x8B93A1)
    private let ledGreen = Color(hex: 0x00FF41)

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()

            VStack(spacing: 10) {
                // Top Mode Bar + Blind PCB Toggle + Settings Gear
                HStack(spacing: 8) {
                    HStack(spacing: 2) {
                        ForEach(TrainerMode.allCases, id: \.self) { mode in
                            Button {
                                viewModel.switchMode(to: mode)
                            } label: {
                                Text(mode.rawValue)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(viewModel.mode == mode ? Color(hex: 0xE4E7EC) : muted)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(viewModel.mode == mode ? Color(hex: 0x252B36) : .clear)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(2)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color(hex: 0x0D0F14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(panelBorder, lineWidth: 1)
                            )
                    )

                    Spacer()

                    // Blind PCB 2x Score Toggle
                    Button {
                        viewModel.toggleBlindMode()
                    } label: {
                        Text(viewModel.isBlindMode ? "2×" : "👁")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(viewModel.isBlindMode ? .black : muted)
                            .frame(width: 34, height: 30)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(viewModel.isBlindMode ? ledGreen : Color(hex: 0x232834))
                            )
                    }
                    .buttonStyle(.plain)

                    // Settings Sheet Gear
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Color(hex: 0xE4E7EC))
                            .frame(width: 34, height: 30)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color(hex: 0x232834))
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(panelBg)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(panelBorder, lineWidth: 1)
                        )
                )

                // Status Readout Bar
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(viewModel.readoutLabel)
                            .font(.system(size: 10.5, weight: .semibold))
                            .tracking(0.5)
                            .foregroundColor(muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)

                        switch viewModel.mode {
                        case .free:
                            Text(viewModel.decodedOutput.isEmpty ? " " : viewModel.decodedOutput)
                                .font(.system(size: 20, weight: .bold, design: .monospaced))
                                .foregroundColor(Color(hex: 0xE4E7EC))
                                .lineLimit(1)
                                .truncationMode(.head)

                        case .drill:
                            HStack(spacing: 6) {
                                let chars = Array(viewModel.drillWord)
                                ForEach(chars.indices, id: \.self) { idx in
                                    let isDone = idx < viewModel.drillLetterIndex
                                    let isCurrent = idx == viewModel.drillLetterIndex && !viewModel.drillGameOver
                                    Text(String(chars[idx]))
                                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                                        .foregroundColor(
                                            isDone ? ledGreen : (isCurrent ? .white : Color(hex: 0x525866))
                                        )
                                        .padding(.bottom, 2)
                                        .overlay(
                                            Rectangle()
                                                .fill(isCurrent ? ledGreen : .clear)
                                                .frame(height: 2),
                                            alignment: .bottom
                                        )
                                }
                            }

                        case .listen:
                            Text(viewModel.listenAwaitingGuess ? "Listen & tap letter..." : "Get ready...")
                                .font(.system(size: 17, weight: .bold, design: .monospaced))
                                .foregroundColor(Color(hex: 0xE4E7EC))
                                .lineLimit(1)
                        }

                        Text(viewModel.readoutCodeText.isEmpty ? " " : viewModel.readoutCodeText)
                            .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                            .tracking(1.2)
                            .foregroundColor(ledGreen)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }

                    Spacer()

                    Button {
                        viewModel.performPrimaryAction()
                    } label: {
                        Text(viewModel.actionButtonTitle)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Color(hex: 0xE4E7EC))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color(hex: 0x232834))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .stroke(panelBorder, lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(panelBg)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(panelBorder, lineWidth: 1)
                        )
                )

                // Main Area: Either Full PCB or No-PCB Drill Pad
                if viewModel.shouldHidePCBInDrill {
                    noPCBDrillPad
                        .frame(maxHeight: .infinity)
                        .transition(.opacity)
                } else {
                    PCBBoardView(viewModel: viewModel)
                        .frame(maxHeight: .infinity)
                        .transition(.opacity)
                }

                Text(
                    viewModel.mode == .listen
                        ? "Koch Method (\(Int(viewModel.listenWPM)) WPM): hit 90% over 10 tries to unlock next letter."
                        : (viewModel.shouldHidePCBInDrill
                            ? "No-PCB Drill (2× Score): tap Hint or miss to peek at the board."
                            : "Tap any LED to hear its code. Open ⚙ for timing, pitch & training wheels.")
                )
                    .font(.system(size: 12))
                    .foregroundColor(muted)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 4)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .frame(maxWidth: 430)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(viewModel: viewModel)
        }
    }

    private var noPCBDrillPad: some View {
        VStack(spacing: 16) {
            Spacer()

            // Large live symbol readout
            Text(viewModel.currentPath.isEmpty ? " " : MorseBoardData.formatMorse(viewModel.currentPath))
                .font(.system(size: 42, weight: .bold, design: .monospaced))
                .tracking(8)
                .foregroundColor(ledGreen)
                .frame(height: 52)

            // Large capacitive keyer pad
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(viewModel.isPressing ? Color(hex: 0x15281A) : Color(hex: 0x121419))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(viewModel.isPressing ? ledGreen : Color(hex: 0x2C313B), lineWidth: 2)
                    )

                VStack(spacing: 18) {
                    Text(viewModel.drillGameOver ? "TAP TO START NEW RUN" : "TAP / HOLD TO KEY")
                        .font(.system(size: 15, weight: .semibold))
                        .tracking(2)
                        .foregroundColor(viewModel.isPressing ? ledGreen : Color(hex: 0x6C7380))

                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Color(hex: 0x1C2028))
                            .frame(width: 240, height: 10)

                        RoundedRectangle(cornerRadius: 5)
                            .fill(ledGreen)
                            .frame(width: max(0, CGFloat(viewModel.holdProgress) * 240), height: 10)

                        Rectangle()
                            .fill(Color(hex: 0x6E7685))
                            .frame(width: 2, height: 18)
                            .offset(x: 119)
                    }
                }
                .allowsHitTesting(false)

                KeyPadTouchOverlay(
                    onDown: { viewModel.startKey() },
                    onUp: { viewModel.endKey() }
                )
            }
            .frame(height: 220)

            Spacer()
        }
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
