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
    case free = "Free"
    case drill = "Drill"
    case listen = "Listen"
}

struct LetterStat: Codable {
    var hits: Int = 0
    var misses: Int = 0

    var total: Int { hits + misses }

    var accuracy: Double {
        guard total > 0 else { return 0.0 }
        return Double(hits) / Double(total)
    }

    var isMastered: Bool {
        total >= 5 && accuracy >= 0.85
    }

    var practiceWeight: Double {
        if total == 0 { return 2.5 }
        let missRate = Double(misses) / Double(total)
        let rarityBonus = max(0.0, 1.2 - Double(total) * 0.08)
        return 1.0 + (missRate * 3.0) + rarityBonus
    }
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

    static func isLeafCode(_ code: String) -> Bool {
        nodeByCode[code + "."] == nil && nodeByCode[code + "-"] == nil
    }

    static func targetResponseTime(forCode code: String) -> Double {
        let dots = Double(code.filter { $0 == "." }.count)
        let dashes = Double(code.filter { $0 == "-" }.count)
        return 1.0 + (dots * 0.15) + (dashes * 0.35)
    }

    /// Returns all trace codes (prefixes) needed to connect the antenna to the given set of letters.
    static func requiredTraceCodes(forLetters letters: Set<String>) -> Set<String> {
        var result = Set<String>()
        for letter in letters {
            guard let code = codeByLetter[letter], !code.isEmpty else { continue }
            for i in 1...code.count {
                result.insert(String(code.prefix(i)))
            }
        }
        return result
    }

    static func formatMorse(_ code: String) -> String {
        code.replacingOccurrences(of: ".", with: "·")
            .replacingOccurrences(of: "-", with: "–")
    }
}

@MainActor
final class MorseViewModel: ObservableObject {
    private static let drillHighScoreKey = "morse_pcb_high_score"
    private static let listenHighScoreKey = "morse_pcb_listen_high_score"
    private static let kochLevelKey = "morse_pcb_koch_level"
    private static let drillLetterStatsKey = "morse_pcb_drill_letter_stats"
    private static let listenLetterStatsKey = "morse_pcb_listen_letter_stats"

    private static let dashThresholdKey = "morse_pcb_dash_threshold_ms"
    private static let commitDelayKey = "morse_pcb_commit_delay_ms"
    private static let listenWpmKey = "morse_pcb_listen_wpm"
    private static let tonePitchKey = "morse_pcb_tone_pitch_hz"
    private static let autoFadeMasteryKey = "morse_pcb_auto_fade_mastery"
    private static let noPCBDrillKey = "morse_pcb_no_pcb_drill"

    @Published var mode: TrainerMode = .free
    @Published var isBlindMode: Bool = false

    // Persisted Settings
    @Published var dashThresholdMs: Double {
        didSet { UserDefaults.standard.set(dashThresholdMs, forKey: Self.dashThresholdKey) }
    }
    @Published var commitDelayMs: Double {
        didSet { UserDefaults.standard.set(commitDelayMs, forKey: Self.commitDelayKey) }
    }
    @Published var listenWPM: Double {
        didSet { UserDefaults.standard.set(listenWPM, forKey: Self.listenWpmKey) }
    }
    @Published var tonePitchHz: Double {
        didSet {
            UserDefaults.standard.set(tonePitchHz, forKey: Self.tonePitchKey)
            audio.setFrequency(tonePitchHz)
        }
    }
    @Published var autoFadeMastery: Bool {
        didSet { UserDefaults.standard.set(autoFadeMastery, forKey: Self.autoFadeMasteryKey) }
    }
    @Published var noPCBDrill: Bool {
        didSet { UserDefaults.standard.set(noPCBDrill, forKey: Self.noPCBDrillKey) }
    }

    @Published var currentPath: String = ""
    @Published var decodedOutput: String = ""

    // Drill Game State
    @Published var drillWord: String = "SOS"
    @Published var drillLetterIndex: Int = 0
    @Published var wordsCompleted: Int = 0
    @Published var drillLives: Int = 3
    @Published var drillGameOver: Bool = false
    @Published var drillScore: Int = 0
    @Published var drillHighScore: Int
    @Published var drillStreak: Int = 0
    @Published var tempRevealPCB: Bool = false
    private var usedWordsInRun: Set<String> = []
    private var drillLetterPromptTime: CFAbsoluteTime = 0
    private var drillLastReleaseTime: CFAbsoluteTime = 0

    // Listen Mode State (Koch Method)
    @Published var kochLevel: Int
    @Published var listenTarget: String = "K"
    @Published var listenScore: Int = 0
    @Published var listenHighScore: Int
    @Published var listenStreak: Int = 0
    @Published var listenAwaitingGuess: Bool = false
    @Published var recentListenResults: [Bool] = []
    @Published private(set) var lastRevealedCode: String? = nil
    private var listenPromptTime: CFAbsoluteTime = 0

    // Timing hooks (overridable in unit tests for fast deterministic execution)
    var listenMissRevealDelay: Double = 0.35
    var listenPostRevealNextDelay: Double = 0.40

    // Separate per-letter stats so Listen accuracy never fades Drill keys
    @Published private(set) var drillLetterStats: [String: LetterStat] = [:]
    @Published private(set) var listenLetterStats: [String: LetterStat] = [:]

    // Shared UI feedback
    @Published var statusOverride: String? = nil
    @Published var errorPath: String? = nil
    @Published var isPressing: Bool = false
    @Published var holdProgress: Double = 0.0

    private let audio: AudioToneEngine
    private let haptics = HapticEngine()

    private var pressStartTime: CFAbsoluteTime = 0
    private var crossedDashThreshold = false
    private var commitWorkItem: DispatchWorkItem?
    private var playbackWorkItems: [DispatchWorkItem] = []
    private var holdTimer: Timer?

    init() {
        let ud = UserDefaults.standard
        let savedDash = ud.double(forKey: Self.dashThresholdKey)
        let savedCommit = ud.double(forKey: Self.commitDelayKey)
        let savedWPM = ud.double(forKey: Self.listenWpmKey)
        let savedPitch = ud.double(forKey: Self.tonePitchKey)
        let savedKoch = ud.integer(forKey: Self.kochLevelKey)

        self.dashThresholdMs = savedDash > 0 ? savedDash : 180
        self.commitDelayMs = savedCommit > 0 ? savedCommit : 450
        self.listenWPM = savedWPM > 0 ? savedWPM : 20
        self.tonePitchHz = savedPitch > 0 ? savedPitch : 720
        self.autoFadeMastery = ud.bool(forKey: Self.autoFadeMasteryKey)
        self.noPCBDrill = ud.bool(forKey: Self.noPCBDrillKey)

        self.drillHighScore = ud.integer(forKey: Self.drillHighScoreKey)
        self.listenHighScore = ud.integer(forKey: Self.listenHighScoreKey)
        self.kochLevel = max(2, min(26, savedKoch == 0 ? 2 : savedKoch))

        self.audio = AudioToneEngine(initialFrequency: savedPitch > 0 ? savedPitch : 720)
        loadLetterStats()
    }

    // MARK: - Computed Properties

    var currentWordLength: Int {
        min(WordDictionary.maxLength, WordDictionary.minLength + (wordsCompleted / 10))
    }

    var wordInTier: Int {
        (wordsCompleted % 10) + 1
    }

    var currentDrillLetter: String {
        let chars = Array(drillWord)
        guard drillLetterIndex < chars.count else { return "" }
        return String(chars[drillLetterIndex])
    }

    var activeKochLetters: [String] {
        Array(WordDictionary.kochOrder.prefix(max(2, min(26, kochLevel))))
    }

    var kochAccuracyPercent: Int {
        guard !recentListenResults.isEmpty else { return 0 }
        let hits = recentListenResults.filter { $0 }.count
        return Int((Double(hits) / Double(recentListenResults.count)) * 100.0)
    }

    /// Drill-only mastery count shown in Settings.
    var masteredCount: Int {
        drillLetterStats.values.filter { $0.isMastered }.count
    }

    /// Auto-fading mastery applies strictly in Drill mode and uses only Drill keying stats.
    func isLetterMastered(_ letter: String) -> Bool {
        guard mode == .drill else { return false }
        return drillLetterStats[letter]?.isMastered ?? false
    }

    var shouldHidePCBInDrill: Bool {
        mode == .drill && noPCBDrill && !tempRevealPCB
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
        switch mode {
        case .free:
            return isBlindMode ? "DECODED OUTPUT  •  BLIND PCB" : "DECODED OUTPUT"
        case .drill:
            let hearts = String(repeating: "♥", count: max(0, drillLives)) + String(repeating: "♡", count: max(0, 3 - drillLives))
            return "\(hearts)  L\(currentWordLength - 2)(\(wordInTier)/10)  •  \(drillScore)  •  BEST \(drillHighScore)"
        case .listen:
            let acc = recentListenResults.isEmpty ? "--%" : "\(kochAccuracyPercent)%"
            return "KOCH \(kochLevel)/26 (\(acc))  •  \(listenScore)  •  BEST \(listenHighScore)"
        }
    }

    var readoutCodeText: String {
        if let override = statusOverride {
            return override
        }
        if mode == .listen {
            return "Active: " + activeKochLetters.joined(separator: " ")
        }
        return MorseBoardData.formatMorse(currentPath)
    }

    var actionButtonTitle: String {
        switch mode {
        case .free: return "Clear"
        case .drill: return drillGameOver ? "Retry" : "Hint"
        case .listen: return "Reset"
        }
    }

    // MARK: - Mode Switching & Settings Actions

    func switchMode(to newMode: TrainerMode) {
        guard mode != newMode else { return }
        mode = newMode
        stopPlayback()
        cancelCommit()
        currentPath = ""
        errorPath = nil
        statusOverride = nil
        tempRevealPCB = false

        switch newMode {
        case .free:
            break
        case .drill:
            resetDrillGame()
        case .listen:
            startListenSession()
        }
    }

    func toggleBlindMode() {
        isBlindMode.toggle()
        haptics.keyUp()
    }

    func resetMasteryStats() {
        drillLetterStats.removeAll()
        listenLetterStats.removeAll()
        saveLetterStats()
    }

    func performPrimaryAction() {
        switch mode {
        case .free:
            stopPlayback()
            cancelCommit()
            decodedOutput = ""
            currentPath = ""
            errorPath = nil
            statusOverride = nil
        case .drill:
            if drillGameOver {
                resetDrillGame()
            } else {
                drillStreak = 0
                if let code = MorseBoardData.codeByLetter[currentDrillLetter] {
                    if noPCBDrill {
                        brieflyRevealPCB(duration: 1.6)
                    }
                    playSequence(code: code, illuminate: true)
                }
            }
        case .listen:
            kochLevel = 2
            UserDefaults.standard.set(kochLevel, forKey: Self.kochLevelKey)
            listenScore = 0
            listenStreak = 0
            recentListenResults = []
            startListenSession()
        }
    }

    private func brieflyRevealPCB(duration: Double) {
        withAnimation(.easeInOut(duration: 0.2)) {
            tempRevealPCB = true
        }
        let hideWork = DispatchWorkItem { [weak self] in
            withAnimation(.easeInOut(duration: 0.2)) {
                self?.tempRevealPCB = false
            }
        }
        playbackWorkItems.append(hideWork)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: hideWork)
    }

    // MARK: - Drill Game Logic

    func resetDrillGame() {
        stopPlayback()
        cancelCommit()
        wordsCompleted = 0
        drillScore = 0
        drillStreak = 0
        drillLives = 3
        drillGameOver = false
        drillLetterIndex = 0
        tempRevealPCB = false
        usedWordsInRun.removeAll()
        currentPath = ""
        errorPath = nil
        statusOverride = nil
        pickNextDrillWord()
    }

    private func pickNextDrillWord() {
        let weights = currentLetterWeights(from: drillLetterStats)
        let next = WordDictionary.pickBalancedWord(
            length: currentWordLength,
            usedWords: usedWordsInRun,
            letterWeights: weights
        )
        usedWordsInRun.insert(next)
        drillWord = next
        drillLetterIndex = 0
        drillLetterPromptTime = CFAbsoluteTimeGetCurrent()
    }

    // MARK: - Listen (Koch) Mode Logic

    func startListenSession() {
        stopPlayback()
        cancelCommit()
        currentPath = ""
        errorPath = nil
        statusOverride = nil
        lastRevealedCode = nil
        nextListenPrompt(delay: 0.25)
    }

    func nextListenPrompt(delay: Double = 0.45) {
        listenAwaitingGuess = false
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.mode == .listen else { return }
            self.pickNextListenTarget()
            self.playListenTargetBlind()
        }
        playbackWorkItems.append(work)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func pickNextListenTarget() {
        let pool = activeKochLetters
        let weights = currentLetterWeights(from: listenLetterStats)

        var totalWeight = 0.0
        let weightedPool: [(String, Double)] = pool.map { ch in
            let w = (weights[ch] ?? 1.5) * (ch == listenTarget && pool.count > 1 ? 0.35 : 1.0)
            totalWeight += w
            return (ch, w)
        }

        var roll = Double.random(in: 0..<max(0.001, totalWeight))
        var chosen = pool.first ?? "K"
        for (ch, w) in weightedPool {
            roll -= w
            if roll <= 0 {
                chosen = ch
                break
            }
        }
        listenTarget = chosen
    }

    func replayListenTarget() {
        guard mode == .listen, listenAwaitingGuess else { return }
        playListenTargetBlind()
    }

    private func playListenTargetBlind() {
        guard let code = MorseBoardData.codeByLetter[listenTarget] else { return }
        stopPlayback()
        currentPath = ""
        errorPath = nil
        statusOverride = nil
        listenAwaitingGuess = true
        listenPromptTime = CFAbsoluteTimeGetCurrent()
        playSequence(code: code, illuminate: false, kochSpeed: true)
    }

    func handleBoardNodeTap(node: MorseNode) {
        if mode == .listen {
            submitListenGuess(node: node)
        } else {
            playSequence(code: node.id, illuminate: true)
        }
    }

    func submitListenGuess(node: MorseNode) {
        guard listenAwaitingGuess else { return }
        listenAwaitingGuess = false
        stopPlayback()

        let reactionSec = CFAbsoluteTimeGetCurrent() - listenPromptTime
        let guessedLetter = node.letter
        let expectedLetter = listenTarget

        if guessedLetter == expectedLetter {
            recordListenLetterResult(expectedLetter, hit: true)
            listenStreak += 1
            recentListenResults.append(true)
            if recentListenResults.count > 10 { recentListenResults.removeFirst() }

            let fastBonus = reactionSec < 1.5 ? 15 : 10
            let mult = min(5, 1 + (listenStreak / 5))
            let blindMult = isBlindMode ? 2 : 1
            let pts = fastBonus * mult * blindMult
            addListenScore(pts)

            currentPath = node.id
            haptics.success()

            if recentListenResults.count == 10 && kochAccuracyPercent >= 90 && kochLevel < 26 {
                kochLevel += 1
                UserDefaults.standard.set(kochLevel, forKey: Self.kochLevelKey)
                recentListenResults.removeAll()
                let unlocked = WordDictionary.kochOrder[kochLevel - 1]
                statusOverride = "UNLOCKED '\(unlocked)'!  +\(pts)"
                nextListenPrompt(delay: 1.0)
            } else {
                statusOverride = reactionSec < 1.5 ? "⚡ \(guessedLetter)  +\(pts)" : "✓ \(guessedLetter)  +\(pts)"
                nextListenPrompt(delay: 0.55)
            }
        } else {
            recordListenLetterResult(expectedLetter, hit: false)
            listenStreak = 0
            recentListenResults.append(false)
            if recentListenResults.count > 10 { recentListenResults.removeFirst() }

            haptics.error()
            errorPath = node.id
            statusOverride = "✗ \(guessedLetter)  —  was \(expectedLetter)"

            let missedCode = MorseBoardData.codeByLetter[expectedLetter]
            let revealWork = DispatchWorkItem { [weak self] in
                guard let self, self.mode == .listen else { return }
                self.errorPath = nil
                if let missedCode {
                    self.lastRevealedCode = missedCode
                    self.playSequence(code: missedCode, illuminate: true, kochSpeed: true) { [weak self] in
                        guard let self, self.mode == .listen else { return }
                        self.nextListenPrompt(delay: self.listenPostRevealNextDelay)
                    }
                } else {
                    self.nextListenPrompt(delay: self.listenPostRevealNextDelay)
                }
            }
            playbackWorkItems.append(revealWork)
            DispatchQueue.main.asyncAfter(deadline: .now() + listenMissRevealDelay, execute: revealWork)
        }
    }

    // MARK: - Keyer Input

    func startKey() {
        if mode == .listen {
            replayListenTarget()
            return
        }
        if mode == .drill && drillGameOver {
            resetDrillGame()
            return
        }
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

        let now = CFAbsoluteTimeGetCurrent()
        let durationMs = (now - pressStartTime) * 1000.0
        drillLastReleaseTime = now
        audio.toneOff()
        haptics.keyUp()

        let symbol = durationMs >= dashThresholdMs ? "-" : "."
        let nextPath = currentPath + symbol

        if MorseBoardData.nodeByCode[nextPath] != nil {
            currentPath = nextPath
            if MorseBoardData.isLeafCode(nextPath) {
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

    // MARK: - Playback

    func playSequence(
        code: String,
        illuminate: Bool,
        kochSpeed: Bool = false,
        onComplete: (() -> Void)? = nil
    ) {
        stopPlayback()
        cancelCommit()
        if illuminate {
            currentPath = ""
        }
        errorPath = nil

        guard let node = MorseBoardData.nodeByCode[code] else {
            onComplete?()
            return
        }
        let dotSec = kochSpeed
            ? max(0.04, 1.2 / max(10.0, listenWPM))
            : max(0.06, (dashThresholdMs / 1000.0) * 0.5)
        let dashSec = dotSec * 3.0
        let gapSec = dotSec

        if illuminate && mode != .listen {
            statusOverride = "\(MorseBoardData.formatMorse(code)) (\(node.letter))"
        }

        var offset: Double = 0.0
        var built = ""

        for ch in code {
            let dur = ch == "-" ? dashSec : dotSec
            built.append(ch)
            let stepPath = built

            let onWork = DispatchWorkItem { [weak self] in
                guard let self else { return }
                if illuminate {
                    self.currentPath = stepPath
                }
                self.audio.toneOn()
                if illuminate {
                    self.haptics.keyDown()
                }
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

        if illuminate || onComplete != nil {
            let finishDelay = illuminate ? offset + 0.35 : offset
            let finishWork = DispatchWorkItem { [weak self] in
                guard let self else { return }
                if illuminate {
                    self.currentPath = ""
                    if self.mode != .listen {
                        self.statusOverride = nil
                    }
                }
                onComplete?()
            }
            playbackWorkItems.append(finishWork)
            DispatchQueue.main.asyncAfter(deadline: .now() + finishDelay, execute: finishWork)
        }
    }

    // MARK: - Commit Logic

    private func scheduleCommit(delayOverride: Double?) {
        cancelCommit()
        let delay = delayOverride ?? max(0.25, commitDelayMs / 1000.0)
        let work = DispatchWorkItem { [weak self] in
            self?.commitCurrentPath()
        }
        commitWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func commitCurrentPath() {
        guard !currentPath.isEmpty, let node = MorseBoardData.nodeByCode[currentPath] else { return }
        let letter = node.letter
        let committedCode = currentPath

        if mode == .free {
            decodedOutput = String((decodedOutput + letter).suffix(24))
            currentPath = ""
        } else if mode == .drill {
            let target = currentDrillLetter
            if letter == target {
                recordDrillLetterResult(target, hit: true)
                drillStreak += 1

                let netResponseSec = max(0.0, drillLastReleaseTime - drillLetterPromptTime)
                let isFast = netResponseSec <= MorseBoardData.targetResponseTime(forCode: committedCode)
                let basePts = isFast ? 15 : 10
                let mult = min(5, 1 + (drillStreak / 5))
                let hardMult = (isBlindMode || noPCBDrill) ? 2 : 1
                let letterPoints = basePts * mult * hardMult
                addDrillScore(letterPoints)
                currentPath = ""

                if drillLetterIndex + 1 < drillWord.count {
                    drillLetterIndex += 1
                    drillLetterPromptTime = CFAbsoluteTimeGetCurrent()
                    statusOverride = isFast ? "⚡ \(letter)  +\(letterPoints)" : "✓ \(letter)  +\(letterPoints)"
                    let clearWork = DispatchWorkItem { [weak self] in
                        self?.statusOverride = nil
                    }
                    playbackWorkItems.append(clearWork)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.28, execute: clearWork)
                } else {
                    let completedLen = drillWord.count
                    let wordBonus = 50 * completedLen * hardMult
                    addDrillScore(wordBonus)
                    wordsCompleted += 1
                    haptics.success()

                    let leveledUp = (wordsCompleted % 10 == 0) && (currentWordLength <= WordDictionary.maxLength)
                    statusOverride = leveledUp
                        ? "LEVEL UP! \(currentWordLength)-LETTER WORDS  +\(wordBonus)"
                        : "WORD CLEAR!  +\(wordBonus)"

                    let nextWordWork = DispatchWorkItem { [weak self] in
                        guard let self else { return }
                        self.pickNextDrillWord()
                        self.statusOverride = nil
                    }
                    playbackWorkItems.append(nextWordWork)
                    DispatchQueue.main.asyncAfter(deadline: .now() + (leveledUp ? 0.90 : 0.42), execute: nextWordWork)
                }
            } else {
                recordDrillLetterResult(target, hit: false)
                drillStreak = 0
                drillLives = max(0, drillLives - 1)
                let wrong = currentPath
                currentPath = ""

                if drillLives == 0 {
                    drillGameOver = true
                    haptics.error()
                    errorPath = wrong
                    statusOverride = "GAME OVER • TAP PAD TO RETRY"
                    let clearErr = DispatchWorkItem { [weak self] in
                        self?.errorPath = nil
                    }
                    playbackWorkItems.append(clearErr)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: clearErr)
                } else {
                    if noPCBDrill, let correctCode = MorseBoardData.codeByLetter[target] {
                        brieflyRevealPCB(duration: 1.4)
                        playSequence(code: correctCode, illuminate: true)
                    }
                    triggerErrorFlash(path: wrong, message: "✗ Got \(letter) (need \(target))")
                }
            }
        }
    }

    // MARK: - Persistence & Helpers

    private func addDrillScore(_ points: Int) {
        drillScore += points
        if drillScore > drillHighScore {
            drillHighScore = drillScore
            UserDefaults.standard.set(drillHighScore, forKey: Self.drillHighScoreKey)
        }
    }

    private func addListenScore(_ points: Int) {
        listenScore += points
        if listenScore > listenHighScore {
            listenHighScore = listenScore
            UserDefaults.standard.set(listenHighScore, forKey: Self.listenHighScoreKey)
        }
    }

    private func recordDrillLetterResult(_ letter: String, hit: Bool) {
        var stat = drillLetterStats[letter] ?? LetterStat()
        if hit { stat.hits += 1 } else { stat.misses += 1 }
        drillLetterStats[letter] = stat
        saveLetterStats()
    }

    private func recordListenLetterResult(_ letter: String, hit: Bool) {
        var stat = listenLetterStats[letter] ?? LetterStat()
        if hit { stat.hits += 1 } else { stat.misses += 1 }
        listenLetterStats[letter] = stat
        saveLetterStats()
    }

    private func currentLetterWeights(from stats: [String: LetterStat]) -> [String: Double] {
        var weights: [String: Double] = [:]
        for ch in WordDictionary.kochOrder {
            weights[ch] = (stats[ch] ?? LetterStat()).practiceWeight
        }
        return weights
    }

    private func loadLetterStats() {
        let ud = UserDefaults.standard
        if let data = ud.data(forKey: Self.drillLetterStatsKey),
           let decoded = try? JSONDecoder().decode([String: LetterStat].self, from: data) {
            drillLetterStats = decoded
        }
        if let data = ud.data(forKey: Self.listenLetterStatsKey),
           let decoded = try? JSONDecoder().decode([String: LetterStat].self, from: data) {
            listenLetterStats = decoded
        }
    }

    private func saveLetterStats() {
        let ud = UserDefaults.standard
        if let data = try? JSONEncoder().encode(drillLetterStats) {
            ud.set(data, forKey: Self.drillLetterStatsKey)
        }
        if let data = try? JSONEncoder().encode(listenLetterStats) {
            ud.set(data, forKey: Self.listenLetterStatsKey)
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
