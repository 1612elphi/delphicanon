import DelphiCore
import Foundation

/// Hex or functional colour notation: `#1e6626`, `rgb()`, `hsl()`, `lab()`, `lch()`, `oklab()`, `oklch()`.
public nonisolated enum ColourNotation {
    public static func parse(_ input: String) -> DelphiColour? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)

        if let colour = parseHex(trimmed) { return colour }

        if let vals = parseFunctional(trimmed, prefix: "rgb") {
            return DelphiColour(r: vals[0] / 255, g: vals[1] / 255, b: vals[2] / 255)
        }
        if let vals = parseFunctional(trimmed, prefix: "hsl") {
            return DelphiColour.fromHSL(h: ColourStyle.wrapped(vals[0]), s: vals[1], l: vals[2])
        }
        if let vals = parseFunctional(trimmed, prefix: "lab") {
            return DelphiColour.fromLAB(l: vals[0], a: vals[1], b: vals[2])
        }
        if let vals = parseFunctional(trimmed, prefix: "lch") {
            return DelphiColour.fromLCH(l: vals[0], c: vals[1], h: vals[2])
        }
        if let vals = parseFunctional(trimmed, prefix: "oklab") {
            return DelphiColour.fromOKLAB(l: vals[0], a: vals[1], b: vals[2])
        }
        if let vals = parseFunctional(trimmed, prefix: "oklch") {
            return DelphiColour.fromOKLCH(l: vals[0], c: vals[1], h: vals[2])
        }

        return nil
    }

    // MARK: - Private

    private static func parseHex(_ input: String) -> DelphiColour? {
        var cleaned = input
        if cleaned.hasPrefix("#") { cleaned = String(cleaned.dropFirst()) }

        if cleaned.count == 3 {
            cleaned = cleaned.map { "\($0)\($0)" }.joined()
        }

        return DelphiColour.fromHex(cleaned)
    }

    private static func parseFunctional(_ input: String, prefix: String) -> [Double]? {
        let lowered = input.lowercased()
        guard lowered.hasPrefix(prefix + "(") && lowered.hasSuffix(")") else { return nil }
        let inner = lowered
            .dropFirst(prefix.count + 1)
            .dropLast()
        let parts = inner
            .replacingOccurrences(of: ",", with: " ")
            .replacingOccurrences(of: "%", with: "")
            .split(separator: " ", omittingEmptySubsequences: true)
            .compactMap { Double($0) }
        // nan traps rgb; cubes overflow
        guard parts.count == 3, parts.allSatisfy({ abs($0) < 1e15 }) else { return nil }
        return parts
    }

    #if DEBUG
    public static func selfCheck() {
        let red = "#FF0000"
        for hue in [0, 360, 720, -360, 1080] { assert(parse("hsl(\(hue) 100% 50%)")?.hex == red, "hue \(hue)") }
        assert(parse("hsl(390 100% 50%)")?.hex == parse("hsl(30 100% 50%)")?.hex && parse("hsl(-30 100% 50%)")?.hex == parse("hsl(330 100% 50%)")?.hex)
        // cubes overflow to nan
        for text in ["lab(1e200 0 0)", "lch(1e200 1e200 0)", "oklab(0 1e200 0)", "oklch(1e200 1e200 40)", "hsl(0 1e308 1e308)"] {
            assert(parse(text) == nil, text)
        }
        assert(parse("3b82f6")?.hex == "#3B82F6" && parse("#abc")?.hex == "#AABBCC" && parse("rgb(59, 130, 246)")?.hex == "#3B82F6")
    }
    #endif
}
