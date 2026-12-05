import XCTest
@testable import MorsePCB

final class MorsePCBTests: XCTestCase {

    func testAll26LettersMappedUniquely() {
        XCTAssertEqual(MorseBoardData.nodes.count, 26)
        XCTAssertEqual(MorseBoardData.nodeByCode.count, 26)
        XCTAssertEqual(MorseBoardData.codeByLetter.count, 26)

        let expectedLetters = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZ".map { String($0) })
        let actualLetters = Set(MorseBoardData.nodes.map { $0.letter })
        XCTAssertEqual(actualLetters, expectedLetters)
    }

    func testLeafNodeDetection() {
        let leaves = ["---", "....", "...-", "..-.", ".-..", ".--.", ".---", "-...", "-..-", "-.-.", "-.--", "--..", "--.-"]
        for code in leaves {
            XCTAssertTrue(MorseBoardData.isLeafCode(code), "Expected \(code) to be a leaf node")
        }

        let prefixes = [".", "-", "..", ".-", "-.", "--", "...", "..-", ".-.", ".--", "-..", "-.-", "--."]
        for code in prefixes {
            XCTAssertFalse(MorseBoardData.isLeafCode(code), "Expected \(code) NOT to be a leaf node")
        }
    }

    func testRequiredTraceCodesForUnlockedKochLetters() {
        // K = "-.-" (needs "-", "-.", "-.-"), M = "--" (needs "-", "--")
        let traces = MorseBoardData.requiredTraceCodes(forLetters: ["K", "M"])
        XCTAssertEqual(traces, Set(["-", "--", "-.", "-.-"]))
        // Unrelated right-side traces must not be included
        XCTAssertFalse(traces.contains("."))
        XCTAssertFalse(traces.contains("..."))
    }

    func testDictionaryCoversAll26LettersPerTier() {
        let allLetters = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZ".map { String($0) })
        for length in WordDictionary.minLength...WordDictionary.maxLength {
            guard let words = WordDictionary.wordsByLength[length] else {
                XCTFail("Missing word tier for length \(length)")
                continue
            }
            XCTAssertEqual(words.count, 60, "Tier \(length) should have 60 words")
            XCTAssertEqual(Set(words).count, 60, "Tier \(length) should have no duplicates")
            for word in words {
                XCTAssertEqual(word.count, length, "Word \(word) does not match length \(length)")
            }
            let covered = Set(words.joined().map { String($0) })
            XCTAssertEqual(covered, allLetters, "Tier \(length) missing letters: \(allLetters.subtracting(covered))")
        }
    }

    func testWordPickerAvoidsRepeats() {
        var used = Set<String>()
        for _ in 0..<60 {
            let word = WordDictionary.pickBalancedWord(length: 3, usedWords: used, letterWeights: [:])
            XCTAssertFalse(used.contains(word), "Word \(word) repeated before pool was exhausted")
            used.insert(word)
        }
        XCTAssertEqual(used.count, 60)
    }

    func testTargetResponseTimeScalesWithComplexity() {
        let eTime = MorseBoardData.targetResponseTime(forCode: ".")
        let qTime = MorseBoardData.targetResponseTime(forCode: "--.-")
        XCTAssertEqual(eTime, 1.15, accuracy: 0.001)
        XCTAssertEqual(qTime, 2.20, accuracy: 0.001)
        XCTAssertGreaterThan(qTime, eTime)
    }

    func testLetterStatMasteryAndWeighting() {
        var stat = LetterStat()
        XCTAssertFalse(stat.isMastered)
        XCTAssertEqual(stat.practiceWeight, 2.5, accuracy: 0.001)

        stat.hits = 4
        XCTAssertFalse(stat.isMastered)

        stat.hits = 5
        XCTAssertTrue(stat.isMastered)

        let weak = LetterStat(hits: 5, misses: 5)
        XCTAssertFalse(weak.isMastered)
        XCTAssertGreaterThan(weak.practiceWeight, stat.practiceWeight)
    }

    @MainActor
    func testListenMissRevealsMissedLetterThenAdvances() {
        let vm = MorseViewModel()
        vm.mode = .listen
        vm.kochLevel = 4
        vm.listenWPM = 28
        vm.listenMissRevealDelay = 0.05
        vm.listenPostRevealNextDelay = 0.05
        vm.listenTarget = "K"
        vm.listenStreak = 3
        vm.listenAwaitingGuess = true

        guard let wrongNode = MorseBoardData.nodeByCode["--"] else {
            XCTFail("Missing node for M")
            return
        }

        // Tap wrong letter M when target is K
        vm.submitListenGuess(node: wrongNode)

        // Immediately after miss: streak reset, wrong node flagged, target NOT overwritten
        XCTAssertEqual(vm.listenStreak, 0)
        XCTAssertEqual(vm.errorPath, "--")
        XCTAssertEqual(vm.listenTarget, "K")
        XCTAssertFalse(vm.listenAwaitingGuess)
        XCTAssertEqual(vm.recentListenResults.last, false)

        // After reveal starts, it must reveal K ("-.-"), not a different letter
        let revealExpectation = expectation(description: "Reveals missed letter K")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            XCTAssertEqual(vm.lastRevealedCode, "-.-", "Should reveal missed letter K (-.-)")
            XCTAssertNil(vm.errorPath)
            revealExpectation.fulfill()
        }

        // After reveal completes, the next prompt must fire and re-enable guessing
        let nextPromptExpectation = expectation(description: "Advances to next Listen prompt")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            XCTAssertTrue(vm.listenAwaitingGuess, "Next Listen prompt should be active after reveal finishes")
            nextPromptExpectation.fulfill()
        }

        wait(for: [revealExpectation, nextPromptExpectation], timeout: 3.0)
    }
}
