import Foundation

/// Curated uppercase A-Z word lists grouped by length for progressive Drill Game levels.
/// Every 10 completed words advances to the next word length (3 -> 4 -> 5 -> 6 -> 7).
enum WordDictionary {
    static let wordsByLength: [Int: [String]] = [
        3: [
            "SOS", "THE", "AND", "RUN", "FOX", "MAP", "KEY", "ICE", "SUN", "SKY",
            "RED", "BOX", "NET", "BIT", "LOG", "RAW", "ZEN", "ARC", "ION", "JET",
            "ORB", "PIN", "RAY", "TAG", "VAN", "WAX", "ZAP", "COD", "GEM", "HUT"
        ],
        4: [
            "CODE", "WAVE", "ECHO", "FIRE", "STAR", "WIND", "IRON", "DARK", "FAST", "ZERO",
            "BYTE", "CORE", "DATA", "FLUX", "GRID", "HACK", "LINK", "NODE", "PING", "SYNC",
            "TAPE", "UNIT", "VOLT", "WIRE", "ZONE", "BEAM", "CHIP", "DIAL", "GATE", "LOOP"
        ],
        5: [
            "MORSE", "RADIO", "PULSE", "SPARK", "LIGHT", "NORTH", "STORM", "CYBER", "AUDIO", "LASER",
            "LOGIC", "MICRO", "PHASE", "PIXEL", "POWER", "QUEUE", "RADAR", "RELAY", "SCOPE", "SHIFT",
            "SOUND", "STACK", "TRACE", "TRACK", "TWEAK", "ULTRA", "VAPOR", "WATCH", "YIELD", "ZEBRA"
        ],
        6: [
            "SIGNAL", "BEACON", "CIPHER", "VECTOR", "BINARY", "SYSTEM", "MATRIX", "SOCKET", "SWITCH", "KERNEL",
            "FILTER", "MODULE", "PACKET", "ROUTER", "SENSOR", "STATIC", "STREAM", "TARGET", "THREAD", "TOGGLE",
            "TUNNEL", "UPLINK", "WIDGET", "WIRING", "OUTPUT", "MEMORY", "BUFFER", "DRIVER", "ENGINE", "CODING"
        ],
        7: [
            "CIRCUIT", "ANTENNA", "MESSAGE", "NETWORK", "VOLTAGE", "COMMAND", "DYNAMIC", "ENCODER", "DECODER", "CHANNEL",
            "CURRENT", "DIGITAL", "DISPLAY", "ELEMENT", "EMITTER", "GATEWAY", "IMPULSE", "MONITOR", "OPTICAL", "PATTERN",
            "PROCESS", "PROGRAM", "RECEIVE", "SCANNER", "STORAGE", "THERMAL", "TRIGGER", "ARCHIVE", "COMPILE", "SILICON"
        ]
    ]

    static let minLength = 3
    static let maxLength = 7

    static func randomWord(length: Int, excluding previous: String) -> String {
        let clamped = max(minLength, min(maxLength, length))
        let pool = wordsByLength[clamped] ?? wordsByLength[3]!
        var candidate = pool.randomElement() ?? "SOS"
        if pool.count > 1 {
            while candidate == previous {
                candidate = pool.randomElement() ?? "SOS"
            }
        }
        return candidate
    }
}
