import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: MorseViewModel
    @Environment(\.dismiss) private var dismiss

    private let ledGreen = Color(hex: 0x00FF41)

    var body: some View {
        NavigationStack {
            Form {
                Section("Keyer Timing") {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Dash Threshold")
                            Spacer()
                            Text("\(Int(viewModel.dashThresholdMs)) ms")
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(ledGreen)
                        }
                        Slider(value: $viewModel.dashThresholdMs, in: 100...320, step: 10)
                            .tint(ledGreen)
                        Text("Holds longer than this register as a dash (–).")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Letter Commit Delay")
                            Spacer()
                            Text("\(Int(viewModel.commitDelayMs)) ms")
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(ledGreen)
                        }
                        Slider(value: $viewModel.commitDelayMs, in: 250...900, step: 25)
                            .tint(ledGreen)
                        Text("Pause after releasing before a letter locks in. Leaf letters commit immediately.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Section("Audio & Listen Mode") {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Listen Speed")
                            Spacer()
                            Text("\(Int(viewModel.listenWPM)) WPM")
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(ledGreen)
                        }
                        Slider(value: $viewModel.listenWPM, in: 12...28, step: 1)
                            .tint(ledGreen)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Tone Pitch")
                            Spacer()
                            Text("\(Int(viewModel.tonePitchHz)) Hz")
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(ledGreen)
                        }
                        Slider(value: $viewModel.tonePitchHz, in: 500...900, step: 10)
                            .tint(ledGreen)
                    }
                }

                Section("Training Wheels") {
                    Toggle("Auto-Fading Mastery", isOn: $viewModel.autoFadeMastery)
                        .tint(ledGreen)
                    Text("In Free & Drill modes, letters with ≥85% accuracy (5+ tries) fade out on the PCB. Mastered: \(viewModel.masteredCount)/26.")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Toggle("No-PCB Drill Mode (2× Score)", isOn: $viewModel.noPCBDrill)
                        .tint(ledGreen)
                    Text("Hides the PCB during Drill and gives you a large keyer pad. Briefly reveals the board on misses or Hint.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section("Stats") {
                    Button(role: .destructive) {
                        viewModel.resetMasteryStats()
                    } label: {
                        Text("Reset Letter Mastery Stats")
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundColor(ledGreen)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
