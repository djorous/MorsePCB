import Foundation
import SwiftUI

enum NodeShapeType {
    case circle
    case horizontalRect
    case verticalRect
}

struct MorseNode: Identifiable {
    let id: String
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

    /// Returns true if no valid letter extends `code` (so we can commit immediately with 0ms wait).
    static func isLeafCode(_ code: String) -> Bool {
        nodeByCode[code + "."] == nil && nodeByCode[code + "-"] == nil
    }

    static func formatMorse(_ code: String) -> String {
        code.replacingOccurrences(of: ".", with: "·")
            .replacingOccurrences(of: "-", with: "–")
    }
}

@MainActor
final class MorseViewModel: ObservableObject {
    private static let highScoreKey = "morse_pcb_high_score"

    @Published var mode: TrainerMode = .free
    @Published var dashThresholdMs: Double = 180
    @Published var currentPath: String = ""
    @Published var decodedOutput: String = ""

    // Drill Game State
    @Published var drillWord: String = "SOS"
    @Published var drillLetterIndex: Int = 0
    @Published var wordsCompleted: Int = 0
    @Published var score: Int = 0
    @Published var highScore: Int = UserDefaults.standard.integer(forKey: highScoreKey)
    @Published var streak: Int = 0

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

    /// Current word length: starts at 3, adds +1 every 10 completed words (up to 7).
    var currentWordLength: Int {
        min(WordDictionary.maxLength, WordDictionary.minLength + (wordsCompleted / 10))
    }

    /// Progress within the current 10-word tier (1...10).
    var wordInTier: Int {
        (wordsCompleted % 10) + 1
    }

    var currentTargetLetter: String {
        let chars = Array(drillWord)
        guard drillLetterIndex < chars.count else { return "" }
        return String(chars[drillLetterIndex])
    }

    var activePrefixes: Set<String> {
        var set = Set<String>()
        guard !currentPath.isEmpty else { return set }
        for i in 1...currentPath.count {
            set.insert(String(currentPath.prefix(i)))
        }
        return set
    }

    var readoutLabel: String {
        if mode == .free {
            return "DECODED OUTPUT"
        } else {
            return "LVL \(currentWordLength - 2) (\(currentWordLength)L • \(wordInTier)/10)  •  SCORE \(score)  •  BEST \(highScore)"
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
            resetDrillGame()
        }
    }

    func resetDrillGame() {
        wordsCompleted = 0
        score = 0
        streak = 0
        drillLetterIndex = 0
        drillWord = WordDictionary.randomWord(length: WordDictionary.minLength, excluding: "")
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
            // Hint plays the current target letter and resets streak multiplier
            streak = 0
            if let code = MorseBoardData.codeByLetter[currentTargetLetter] {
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
            if MorseBoardData.isLeafCode(nextPath) {
                // Leaf node (e.g. O, H, V, F, L, P, J, B, X, C, Y, Z, Q): commit immediately after a brief visual flash
                scheduleCommit(delayOverride: 0.14)
            } else {
                scheduleCommit(delayOverride: nil)
            }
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
            self.statusOverride = nil
        }
        playbackWorkItems.append(clearWork)
        DispatchQueue.main.asyncAfter(deadline: .now() + offset + 0.40, execute: clearWork)
    }

    private func scheduleCommit(delayOverride: Double?) {
        cancelCommit()
        // Snappy ~450ms inter-letter pause at 180ms threshold (scales with slider)
        let delay = delayOverride ?? max(0.36, (dashThresholdMs / 1000.0) * 2.5)
        let work = DispatchWorkItem { [weak self] in
            self?.commitCurrentPath()
        }
        commitWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func commitCurrentPath() {
        guard !currentPath.isEmpty, let node = MorseBoardData.nodeByCode[currentPath] else { return }
        let letter = node.letter

        if mode == .free {
            decodedOutput = String((decodedOutput + letter).suffix(24))
            currentPath = ""
        } else {
            let target = currentTargetLetter
            if letter == target {
                streak += 1
                let multiplier = min(5, 1 + (streak / 5))
                let letterPoints = 10 * multiplier
                addScore(letterPoints)
                currentPath = ""

                if drillLetterIndex + 1 < drillWord.count {
                    drillLetterIndex += 1
                    statusOverride = "✓ \(letter)  +\(letterPoints)"
                    let clearWork = DispatchWorkItem { [weak self] in
                        self?.statusOverride = nil
                    }
                    playbackWorkItems.append(clearWork)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.28, execute: clearWork)
                } else {
                    // Word completed!
                    let completedLen = drillWord.count
                    let wordBonus = 50 * completedLen
                    addScore(wordBonus)
                    wordsCompleted += 1
                    haptics.success()

                    let leveledUp = (wordsCompleted % 10 == 0) && (currentWordLength <= WordDictionary.maxLength)
                    statusOverride = leveledUp
                        ? "LEVEL UP! \(currentWordLength)-LETTER WORDS  +\(wordBonus)"
                        : "WORD CLEAR!  +\(wordBonus)"

                    let nextWordWork = DispatchWorkItem { [weak self] in
                        guard let self else { return }
                        self.drillLetterIndex = 0
                        self.drillWord = WordDictionary.randomWord(
                            length: self.currentWordLength,
                            excluding: self.drillWord
                        )
                        self.statusOverride = nil
                    }
                    playbackWorkItems.append(nextWordWork)
                    DispatchQueue.main.asyncAfter(deadline: .now() + (leveledUp ? 0.95 : 0.45), execute: nextWordWork)
                }
            } else {
                streak = 0
                let wrong = currentPath
                currentPath = ""
                triggerErrorFlash(path: wrong, message: "✗ Got \(letter) (need \(target))")
            }
        }
    }

    private func addScore(_ points: Int) {
        score += points
        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: Self.highScoreKey)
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
