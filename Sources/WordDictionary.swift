import Foundation

/// Balanced 300-word Morse training dictionary (60 words per length 3..7).
/// Every length tier covers all 26 letters A-Z, including rare Morse characters (Q, Z, X, J, K, V, W, Y).
enum WordDictionary {
    static let kochOrder: [String] = [
        "K", "M", "R", "S", "U", "A", "P", "T", "L", "O",
        "W", "I", "N", "J", "E", "F", "Y", "V", "G", "Q",
        "Z", "H", "B", "C", "D", "X"
    ]

    static let wordsByLength: [Int: [String]] = [
        3: [
            "SOS", "THE", "AND", "RUN", "FOX", "MAP", "KEY", "ICE", "SUN", "SKY",
            "RED", "BOX", "NET", "BIT", "LOG", "RAW", "ZEN", "ARC", "ION", "JET",
            "ORB", "PIN", "RAY", "TAG", "VAN", "WAX", "ZAP", "COD", "GEM", "HUT",
            "JAW", "JOG", "JUG", "QUO", "VEX", "VOW", "WIG", "WOK", "YAK", "ZIG",
            "ZIP", "ZOO", "AXE", "FAX", "HEX", "LUX", "MIX", "NIX", "PAX", "POX",
            "SIX", "TAX", "TUX", "BAY", "CRY", "DRY", "FLY", "GYM", "JOY", "PLY"
        ],
        4: [
            "CODE", "WAVE", "ECHO", "FIRE", "STAR", "WIND", "IRON", "DARK", "FAST", "ZERO",
            "BYTE", "CORE", "DATA", "FLUX", "GRID", "HACK", "LINK", "NODE", "PING", "SYNC",
            "TAPE", "UNIT", "VOLT", "WIRE", "ZONE", "BEAM", "CHIP", "DIAL", "GATE", "LOOP",
            "QUAD", "QUIT", "QUIZ", "JAZZ", "JINX", "JUMP", "JURY", "APEX", "AXLE", "COAX",
            "CRUX", "EXAM", "EXIT", "LYNX", "NEXT", "ONYX", "TEXT", "VARY", "VAST", "VENT",
            "VERB", "VIEW", "VOID", "WAVY", "WOLF", "WORK", "YAWN", "ZEST", "ZINC", "ZOOM"
        ],
        5: [
            "MORSE", "RADIO", "PULSE", "SPARK", "LIGHT", "NORTH", "STORM", "CYBER", "AUDIO", "LASER",
            "LOGIC", "MICRO", "PHASE", "PIXEL", "POWER", "QUEUE", "RADAR", "RELAY", "SCOPE", "SHIFT",
            "SOUND", "STACK", "TRACE", "TRACK", "TWEAK", "ULTRA", "VAPOR", "WATCH", "YIELD", "ZEBRA",
            "QUARK", "QUART", "QUERY", "QUEST", "QUICK", "QUIET", "QUOTA", "QUOTE", "JOKER", "JOLLY",
            "JOUST", "JUDGE", "JUICE", "JUMBO", "JUMPY", "AXIAL", "BOXER", "DETOX", "EXACT", "EXERT",
            "EXTRA", "FIXED", "INDEX", "MIXER", "NEXUS", "OXIDE", "PROXY", "SIXTY", "TOXIC", "VIXEN"
        ],
        6: [
            "SIGNAL", "BEACON", "CIPHER", "VECTOR", "BINARY", "SYSTEM", "MATRIX", "SOCKET", "SWITCH", "KERNEL",
            "FILTER", "MODULE", "PACKET", "ROUTER", "SENSOR", "STATIC", "STREAM", "TARGET", "THREAD", "TOGGLE",
            "TUNNEL", "UPLINK", "WIDGET", "WIRING", "OUTPUT", "MEMORY", "BUFFER", "DRIVER", "ENGINE", "CODING",
            "QUARTZ", "QUENCH", "QUIVER", "QUORUM", "JACKET", "JARGON", "JIGSAW", "JOCKEY", "JOVIAL", "JUNGLE",
            "JUNIOR", "JIGGLE", "APEXES", "CONVEX", "DUPLEX", "EXPORT", "GALAXY", "INFLUX", "OXYGEN", "PREFIX",
            "REFLEX", "SYNTAX", "VORTEX", "WIZARD", "ZIGZAG", "ZODIAC", "ZYGOTE", "VALLEY", "VELVET", "VOYAGE"
        ],
        7: [
            "CIRCUIT", "ANTENNA", "MESSAGE", "NETWORK", "VOLTAGE", "COMMAND", "DYNAMIC", "ENCODER", "DECODER", "CHANNEL",
            "CURRENT", "DIGITAL", "DISPLAY", "ELEMENT", "EMITTER", "GATEWAY", "IMPULSE", "MONITOR", "OPTICAL", "PATTERN",
            "PROCESS", "PROGRAM", "RECEIVE", "SCANNER", "STORAGE", "THERMAL", "TRIGGER", "ARCHIVE", "COMPILE", "SILICON",
            "QUALITY", "QUANTUM", "QUARTER", "QUARTET", "QUERIED", "QUICKEN", "QUIETLY", "QUILTED", "JACKPOT", "JAVELIN",
            "JEALOUS", "JIGSAWS", "JOCULAR", "JOURNAL", "JOURNEY", "JOYRIDE", "JUBILEE", "JUKEBOX", "JUGGLER", "JUSTIFY",
            "COMPLEX", "CONTEXT", "DIOXIDE", "EXAMPLE", "EXHAUST", "EXHIBIT", "EXPLAIN", "EXPLORE", "EXTRACT", "ZEALOUS"
        ]
    ]

    static let minLength = 3
    static let maxLength = 7

    static func pickBalancedWord(
        length: Int,
        usedWords: Set<String>,
        letterWeights: [String: Double]
    ) -> String {
        let clamped = max(minLength, min(maxLength, length))
        let pool = wordsByLength[clamped] ?? wordsByLength[3]!
        let available = pool.filter { !usedWords.contains($0) }
        let candidates = available.isEmpty ? pool : available

        var bestWord = candidates.randomElement() ?? "SOS"
        var bestScore = -1.0

        for word in candidates.shuffled().prefix(18) {
            let uniqueLetters = Set(word.map { String($0) })
            let weightSum = uniqueLetters.reduce(0.0) { acc, ch in
                acc + (letterWeights[ch] ?? 1.5)
            }
            let jitter = Double.random(in: 0.0...0.6)
            let total = weightSum + jitter
            if total > bestScore {
                bestScore = total
                bestWord = word
            }
        }
        return bestWord
    }
}
