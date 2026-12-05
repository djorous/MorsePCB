import Foundation
import SwiftUI

enum NodeShapeType {
    case circle
    case horizontalRect
    case verticalRect
}

struct MorseNode: Identifiable {
    let id: String // Morse code sequence, e.g. ".-"
    let letter: String
    let type: NodeShapeType
    let x: CGFloat
    let y: CGFloat
    let lx: CGFloat
    let ly: CGFloat

    var parentCode: String {
        String(id.dropLast())
    }
}

enum TrainerMode: String, CaseIterable {
    case free = "Free Key"
    case drill = "Drill"
}

enum MorseBoardData {
    static let logicalWidth: CGFloat = 360
    static let logicalHeight: CGFloat = 540
    static let antennaPoint = CGPoint(x: 181, y: 86)

    static let nodes: [MorseNode] = [
        // Left side (starts with '-')
        MorseNode(id: "-",    letter: "T", type: .horizontalRect, x: 146, y: 86,  lx: 146, ly: 61),
        MorseNode(id: "--",   letter: "M", type: .horizontalRect, x: 96,  y: 86,  lx: 96,  ly: 61),
        MorseNode(id: "---",  letter: "O", type: .horizontalRect, x: 46,  y: 86,  lx: 46,  ly: 61),
        MorseNode(id: "--.",  letter: "G", type: .circle,         x: 96,  y: 138, lx: 118, ly: 138),
        MorseNode(id: "--.-", letter: "Q", type: .horizontalRect, x: 46,  y: 138, lx: 46,  ly: 160),
        MorseNode(id: "--..", letter: "Z", type: .circle,         x: 96,  y: 186, lx: 117, ly: 186),

        MorseNode(id: "-.",   letter: "N", type: .circle,         x: 146, y: 236, lx: 166, ly: 224),
        MorseNode(id: "-.-",  letter: "K", type: .horizontalRect, x: 96,  y: 236, lx: 96,  ly: 212),
        MorseNode(id: "-.--", letter: "Y", type: .horizontalRect, x: 46,  y: 236, lx: 46,  ly: 212),
        MorseNode(id: "-.-.", letter: "C", type: .circle,         x: 96,  y: 286, lx: 117, ly: 278),

        MorseNode(id: "-..",  letter: "D", type: .circle,         x: 146, y: 338, lx: 167, ly: 326),
        MorseNode(id: "-..-", letter: "X", type: .horizontalRect, x: 96,  y: 338, lx: 66,  ly: 338),
        MorseNode(id: "-...", letter: "B", type: .circle,         x: 146, y: 388, lx: 121, ly: 388),

        // Right side (starts with '.')
        MorseNode(id: ".",    letter: "E", type: .circle,         x: 212, y: 86,  lx: 212, ly: 61),
        MorseNode(id: "..",   letter: "I", type: .circle,         x: 252, y: 86,  lx: 252, ly: 61),
        MorseNode(id: "...",  letter: "S", type: .circle,         x: 292, y: 86,  lx: 292, ly: 61),
        MorseNode(id: "....", letter: "H", type: .circle,         x: 330, y: 86,  lx: 330, ly: 61),
        MorseNode(id: "...-", letter: "V", type: .verticalRect,   x: 292, y: 138, lx: 314, ly: 138),
        MorseNode(id: "..-",  letter: "U", type: .verticalRect,   x: 252, y: 138, lx: 228, ly: 138),
        MorseNode(id: "..-.", letter: "F", type: .circle,         x: 252, y: 186, lx: 274, ly: 186),

        MorseNode(id: ".-",   letter: "A", type: .verticalRect,   x: 212, y: 236, lx: 190, ly: 246),
        MorseNode(id: ".-.",  letter: "R", type: .circle,         x: 252, y: 236, lx: 252, ly: 262),
        MorseNode(id: ".-..", letter: "L", type: .circle,         x: 292, y: 236, lx: 314, ly: 236),

        MorseNode(id: ".--",  letter: "W", type: .verticalRect,   x: 212, y: 338, lx: 188, ly: 348),
        MorseNode(id: ".--.", letter: "P", type: .circle,         x: 252, y: 338, lx: 274, ly: 338),
        MorseNode(id: ".---", letter: "J", type: .verticalRect,   x: 212, y: 388, lx: 232, ly: 388)
    ]

    static let nodeByCode: [String: MorseNode] = Dictionary(
        uniqueKeysWithValues: nodes.map { ($0.id, $0) }
    )

    static let codeByLetter: [String: String] = Dictionary(
        uniqueKeysWithValues: nodes.map { ($0.letter, $0.id) }
    )

    static func formatMorse(_ code: String) -> String {
        code.replacingOccurrences(of: ".", with: "·")
            .replacingOccurrences(of: "-", with: "–")
    }
}

@MainActor
final class MorseViewModel: ObservableObject {
    @Published var mode: TrainerMode = .free
    @Published var dashThresholdMs: Double = 180
    @Published var currentPath: String = ""
    @Published var decodedOutput: String = ""
    @Published var drillTarget: String = "E"
    @Published var drillStreak: Int = 0
    @Published var statusOverride: String? = nil
    @Published var errorPath: String? = nil
    @Published var isPressing: Bool = false
    @Published var holdProgress: Double = 0.0

    private let audio = AudioToneEngine()
    private let haptics = HapticEngine()

    private var pressStartTime: CFAbsoluteTime = 0
    private var crossedDashThreshold = false
    private var commitWorkItem: DispatchWorkItem?
    private var playbackWorkItems: [DispatchWorkItem] = []
    private var holdTimer: Timer?

    var activePrefixes: Set<String> {
        var set = Set<String>()
        guard !currentPath.isEmpty else { return set }
        for i in 1...currentPath.count {
            set.insert(String(currentPath.prefix(i)))
        }
        return set
    }

    var readoutLabel: String {
        mode == .free ? "DECODED OUTPUT" : "DRILL MODE  •  STREAK: \(drillStreak)"
    }

    var readoutMainText: String {
        if mode == .free {
            return decodedOutput.isEmpty ? " " : decodedOutput
        } else {
            return "Key: \(drillTarget)"
        }
    }

    var readoutCodeText: String {
        if let override = statusOverride {
            return override
        }
        return MorseBoardData.formatMorse(currentPath)
    }

    var actionButtonTitle: String {
        mode == .free ? "Clear" : "Hint"
    }

    func switchMode(to newMode: TrainerMode) {
        guard mode != newMode else { return }
        mode = newMode
        stopPlayback()
        cancelCommit()
        currentPath = ""
        errorPath = nil
        statusOverride = nil
        if newMode == .drill {
            drillStreak = 0
            pickNextDrill()
        }
    }

    func performPrimaryAction() {
        if mode == .free {
            stopPlayback()
            cancelCommit()
            decodedOutput = ""
            currentPath = ""
            errorPath = nil
            statusOverride = nil
        } else {
            if let code = MorseBoardData.codeByLetter[drillTarget] {
                playSequence(code: code)
            }
        }
    }

    func startKey() {
        guard !isPressing else { return }
        stopPlayback()
        cancelCommit()
        errorPath = nil
        statusOverride = nil
        isPressing = true
        crossedDashThreshold = false
        pressStartTime = CFAbsoluteTimeGetCurrent()
        holdProgress = 0.0

        audio.toneOn()
        haptics.keyDown()

        holdTimer?.invalidate()
        holdTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateHoldProgress()
            }
        }
    }

    private func updateHoldProgress() {
        guard isPressing else { return }
        let elapsedMs = (CFAbsoluteTimeGetCurrent() - pressStartTime) * 1000.0
        holdProgress = min(1.0, elapsedMs / (dashThresholdMs * 2.0))
        if !crossedDashThreshold && elapsedMs >= dashThresholdMs {
            crossedDashThreshold = true
            haptics.dashThresholdCrossed()
        }
    }

    func endKey() {
        guard isPressing else { return }
        isPressing = false
        holdTimer?.invalidate()
        holdTimer = nil
        holdProgress = 0.0

        let durationMs = (CFAbsoluteTimeGetCurrent() - pressStartTime) * 1000.0
        audio.toneOff()
        haptics.keyUp()

        let symbol = durationMs >= dashThresholdMs ? "-" : "."
        let nextPath = currentPath + symbol

        if MorseBoardData.nodeByCode[nextPath] != nil {
            currentPath = nextPath
            scheduleCommit()
        } else {
            let prev = currentPath
            currentPath = ""
            triggerErrorFlash(path: prev.isEmpty ? nil : prev, message: "INVALID")
        }
    }

    func playSequence(code: String) {
        stopPlayback()
        cancelCommit()
        currentPath = ""
        errorPath = nil

        guard let node = MorseBoardData.nodeByCode[code] else { return }
        let dotSec = max(0.07, (dashThresholdMs / 1000.0) * 0.5)
        let dashSec = dotSec * 3.0
        let gapSec = dotSec

        statusOverride = "\(MorseBoardData.formatMorse(code)) (\(node.letter))"

        var offset: Double = 0.0
        var built = ""

        for ch in code {
            let dur = ch == "-" ? dashSec : dotSec
            built.append(ch)
            let stepPath = built

            let onWork = DispatchWorkItem { [weak self] in
                guard let self else { return }
                self.currentPath = stepPath
                self.audio.toneOn()
                self.haptics.keyDown()
            }
            let offWork = DispatchWorkItem { [weak self] in
                guard let self else { return }
                self.audio.toneOff()
            }

            playbackWorkItems.append(onWork)
            playbackWorkItems.append(offWork)
            DispatchQueue.main.asyncAfter(deadline: .now() + offset, execute: onWork)
            DispatchQueue.main.asyncAfter(deadline: .now() + offset + dur, execute: offWork)

            offset += dur + gapSec
        }

        let clearWork = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.currentPath = ""
            if self.mode == .free {
                self.statusOverride = nil
            } else {
                self.statusOverride = nil
            }
        }
        playbackWorkItems.append(clearWork)
        DispatchQueue.main.asyncAfter(deadline: .now() + offset + 0.45, execute: clearWork)
    }

    private func scheduleCommit() {
        cancelCommit()
        let letterGapSec = max(0.42, (dashThresholdMs / 1000.0) * 2.6)
        let work = DispatchWorkItem { [weak self] in
            self?.commitCurrentPath()
        }
        commitWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + letterGapSec, execute: work)
    }

    private func commitCurrentPath() {
        guard !currentPath.isEmpty, let node = MorseBoardData.nodeByCode[currentPath] else { return }
        let letter = node.letter

        if mode == .free {
            decodedOutput = String((decodedOutput + letter).suffix(24))
            currentPath = ""
        } else {
            if letter == drillTarget {
                drillStreak += 1
                haptics.success()
                statusOverride = "✓ \(letter)"
                let work = DispatchWorkItem { [weak self] in
                    guard let self else { return }
                    self.currentPath = ""
                    self.statusOverride = nil
                    self.pickNextDrill()
                }
                playbackWorkItems.append(work)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.30, execute: work)
            } else {
                drillStreak = 0
                let wrong = currentPath
                currentPath = ""
                triggerErrorFlash(path: wrong, message: "✗ Got \(letter)")
            }
        }
    }

    private func triggerErrorFlash(path: String?, message: String) {
        haptics.error()
        errorPath = path
        statusOverride = message
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.errorPath = nil
            self.statusOverride = nil
        }
        playbackWorkItems.append(work)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: work)
    }

    private func pickNextDrill() {
        let letters = Array(MorseBoardData.codeByLetter.keys)
        var next = drillTarget
        while next == drillTarget, let candidate = letters.randomElement() {
            next = candidate
        }
        drillTarget = next
    }

    private func cancelCommit() {
        commitWorkItem?.cancel()
        commitWorkItem = nil
    }

    private func stopPlayback() {
        for item in playbackWorkItems {
            item.cancel()
        }
        playbackWorkItems.removeAll()
        audio.toneOff()
    }
}
