import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = MorseViewModel()

    private let bg = Color(hex: 0x0E1014)
    private let panelBg = Color(hex: 0x161920)
    private let panelBorder = Color(hex: 0x2A2F3A)
    private let muted = Color(hex: 0x8B93A1)
    private let ledGreen = Color(hex: 0x00FF41)

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()

            VStack(spacing: 10) {
                // Top Mode & Threshold Controls
                HStack(spacing: 10) {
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

                    HStack(spacing: 6) {
                        Text("\(Int(viewModel.dashThresholdMs))ms")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundColor(muted)
                            .frame(width: 42, alignment: .trailing)

                        Slider(value: $viewModel.dashThresholdMs, in: 110...320, step: 10)
                            .tint(ledGreen)
                            .frame(width: 90)
                    }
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
                            .tracking(0.6)
                            .foregroundColor(muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        if viewModel.mode == .free {
                            Text(viewModel.decodedOutput.isEmpty ? " " : viewModel.decodedOutput)
                                .font(.system(size: 20, weight: .bold, design: .monospaced))
                                .foregroundColor(Color(hex: 0xE4E7EC))
                                .lineLimit(1)
                                .truncationMode(.head)
                        } else {
                            // Progressive Word Display: green = done, bright underlined = current, dim = upcoming
                            HStack(spacing: 6) {
                                let chars = Array(viewModel.drillWord)
                                ForEach(chars.indices, id: \.self) { idx in
                                    let isDone = idx < viewModel.drillLetterIndex
                                    let isCurrent = idx == viewModel.drillLetterIndex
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
                        }

                        Text(viewModel.readoutCodeText.isEmpty ? " " : viewModel.readoutCodeText)
                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .tracking(1.6)
                            .foregroundColor(ledGreen)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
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

                // Interactive PCB Card
                PCBBoardView(viewModel: viewModel)
                    .frame(maxHeight: .infinity)

                Text("Tap any LED to hear & watch its code. Circles = dot (·), rectangles = dash (–).")
                    .font(.system(size: 12))
                    .foregroundColor(muted)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 4)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .frame(maxWidth: 430)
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
