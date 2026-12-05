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
        // Leaf nodes have no valid child extensions
        let leaves = ["---", "....", "...-", "..-.", ".-..", ".--.", ".---", "-...", "-..-", "-.-.", "-.--", "--..", "--.-"]
        for code in leaves {
            XCTAssertTrue(MorseBoardData.isLeafCode(code), "Expected \(code) to be a leaf node")
        }

        // Prefix nodes must NOT auto-commit as leaves
        let prefixes = [".", "-", "..", ".-", "-.", "--", "...", "..-", ".-.", ".--", "-..", "-.-", "--."]
        for code in prefixes {
            XCTAssertFalse(MorseBoardData.isLeafCode(code), "Expected \(code) NOT to be a leaf node")
        }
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
        let eTime = MorseBoardData.targetResponseTime(forCode: ".")      // 1.0 + 0.15 = 1.15
        let qTime = MorseBoardData.targetResponseTime(forCode: "--.-")   // 1.0 + 0.15 + 1.05 = 2.20
        XCTAssertEqual(eTime, 1.15, accuracy: 0.001)
        XCTAssertEqual(qTime, 2.20, accuracy: 0.001)
        XCTAssertGreaterThan(qTime, eTime)
    }

    func testLetterStatMasteryAndWeighting() {
        var stat = LetterStat()
        XCTAssertFalse(stat.isMastered)
        XCTAssertEqual(stat.practiceWeight, 2.5, accuracy: 0.001)

        // 4 hits -> not enough tries yet
        stat.hits = 4
        XCTAssertFalse(stat.isMastered)

        // 5 hits, 0 misses -> 100% accuracy, mastered
        stat.hits = 5
        XCTAssertTrue(stat.isMastered)

        // 5 hits, 5 misses -> 50% accuracy, not mastered, higher practice weight
        var weak = LetterStat(hits: 5, misses: 5)
        XCTAssertFalse(weak.isMastered)
        XCTAssertGreaterThan(weak.practiceWeight, stat.practiceWeight)
    }
}
