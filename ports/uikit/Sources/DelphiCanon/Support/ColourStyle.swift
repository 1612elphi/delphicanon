import DelphiCore
import Foundation

/// How colours are written: the host's colour settings over each notation's own form.
public nonisolated struct ColourStyle: Equatable, Sendable {
    public enum HexCase: String, Sendable {
        /// The hex's own case.
        case auto, lower, upper
    }

    /// Whether the nearest colour name shows.
    public var showsNames: Bool
    public var hexCase: HexCase
    public var hexHash: Bool
    /// Decimals of every fractional notation; nil keeps each one's own.
    public var precision: Int?

    public init(showsNames: Bool = true, hexCase: HexCase = .auto, hexHash: Bool = true, precision: Int? = nil) {
        self.showsNames = showsNames
        self.hexCase = hexCase
        self.hexHash = hexHash
        self.precision = precision
    }

    public func hex(_ colour: DelphiColour) -> String {
        hex(colour.hex)
    }

    /// `code` is hex digits with or without `#`.
    public func hex(_ code: String) -> String {
        var digits = code.hasPrefix("#") ? String(code.dropFirst()) : code
        switch hexCase {
        case .auto: break
        case .lower: digits = digits.lowercased()
        case .upper: digits = digits.uppercased()
        }
        return hexHash ? "#" + digits : digits
    }

    public func string(_ colour: DelphiColour, in format: ColourFormat) -> String {
        switch format {
        case .hex:
            return hex(colour)
        case .rgb:
            return colour.rgbString
        case .hsl:
            let c = colour.hsl
            return "hsl(\(hue(c.h, 0)), \(number(c.s, 0))%, \(number(c.l, 0))%)"
        case .lab:
            let c = colour.lab
            return "lab(\(number(c.l, 1)) \(number(c.a, 1)) \(number(c.b, 1)))"
        case .lch:
            let c = colour.lch
            return "lch(\(number(c.l, 1)) \(number(c.c, 1)) \(hue(c.h, 1)))"
        case .oklab:
            let c = colour.oklab
            return "oklab(\(number(c.l, 4)) \(number(c.a, 4)) \(number(c.b, 4)))"
        case .oklch:
            let c = colour.oklch
            return "oklch(\(number(c.l, 4)) \(number(c.c, 4)) \(hue(c.h, 1)))"
        }
    }

    /// `value` with `precision` decimals, or `own` without one.
    public func number(_ value: Double, _ own: Int) -> String {
        Self.fixed(value, precision ?? own)
    }

    /// `number` for a hue in 0...360; one that rounds to 360 is 0.
    public func hue(_ degrees: Double, _ own: Int) -> String {
        Self.hue(degrees, precision ?? own)
    }

    public static func hue(_ degrees: Double, _ decimals: Int) -> String {
        let text = fixed(degrees, decimals)
        return Double(text).map { $0 >= 360 } == true ? fixed(0, decimals) : text
    }

    /// `decimals` places, ties away from zero as JavaScript's `toFixed`, without a minus on zero.
    public static func fixed(_ value: Double, _ decimals: Int) -> String {
        let scale = pow(10, Double(decimals))
        let scaled = value * scale
        // printf rounds ties to even
        let isTie = abs(scaled) < 1e15 && abs(scaled - scaled.rounded(.towardZero)) == 0.5 && (-scaled).addingProduct(value, scale) == 0
        let text = String(format: "%.\(decimals)f", isTie ? scaled.rounded(.toNearestOrAwayFromZero) / scale : value)
        return text.hasPrefix("-") && text.dropFirst().allSatisfy { $0 == "0" || $0 == "." } ? String(text.dropFirst()) : text
    }

    /// A hue in 0..<360.
    public static func wrapped(_ degrees: Double) -> Double {
        let turn = degrees.truncatingRemainder(dividingBy: 360)
        // -1e-14 + 360 is 360
        return turn < 0 ? (turn + 360).truncatingRemainder(dividingBy: 360) : turn
    }

    #if DEBUG
    /// Vectors from the web's `format-prefs-test.ts` and `inv-colour-test.ts`.
    public static func selfCheck() {
        let own = ColourStyle()
        let blue = DelphiColour.fromHex("3B82F6")!
        assert(own.hex(blue) == "#3B82F6" && own.string(blue, in: .hex) == "#3B82F6")
        assert(own.hex("#3b82f6") == "#3b82f6")
        for (code, hexCase, hash, out) in [
            ("#3b82f6", HexCase.upper, true, "#3B82F6"), ("#3b82f6", .upper, false, "3B82F6"), ("#3B82F6", .lower, true, "#3b82f6"),
            ("3B82F6", .lower, true, "#3b82f6"), ("3b82f6", .lower, false, "3b82f6"),
        ] {
            assert(ColourStyle(hexCase: hexCase, hexHash: hash).hex(code) == out)
        }
        // defaults print what ColourFormat prints
        for format in ColourFormat.allCases { assert(own.string(blue, in: format) == format.formatted(blue), format.rawValue) }

        let whole = ColourStyle(precision: 0)
        assert(whole.string(blue, in: .hsl) == "hsl(217, 91%, 60%)")
        assert(whole.string(blue, in: .lab) == "lab(56 18 -64)")
        assert(whole.string(blue, in: .oklab) == "oklab(1 0 0)")
        assert(whole.string(blue, in: .oklch) == "oklch(1 0 260)")
        assert(whole.string(blue, in: .rgb) == "rgb(59, 130, 246)")
        assert(whole.string(DelphiColour.fromHex("FF0000")!, in: .lab) == "lab(53 80 67)")
        assert(ColourStyle(precision: 3).string(blue, in: .hsl) == "hsl(217.219, 91.220%, 59.804%)")
        assert(ColourStyle(precision: 2).string(DelphiColour.fromHex("7F7F80")!, in: .oklab) == "oklab(0.60 0.00 0.00)")

        // hue 359.76, and oklch 359.96
        assert(own.string(DelphiColour.fromHex("FF0001")!, in: .hsl) == "hsl(0, 100%, 50%)")
        assert(ColourStyle(precision: 1).string(DelphiColour.fromHex("FF0001")!, in: .hsl) == "hsl(359.8, 100.0%, 50.0%)")
        assert(own.string(DelphiColour.fromHex("26000F")!, in: .oklch) == "oklch(0.1740 0.0705 0.0)")

        assert(fixed(-0.004, 2) == "0.00" && fixed(-0.006, 2) == "-0.01" && fixed(-0.0, 1) == "0.0")
        assert(fixed(22.5, 0) == "23" && fixed(-22.5, 0) == "-23" && fixed(0.125, 2) == "0.13" && fixed(1.005, 2) == "1.00" && fixed(1.45, 1) == "1.4")
        assert(wrapped(-1e-14) == 0 && wrapped(720) == 0 && wrapped(-30) == 330 && wrapped(1085) == 5 && wrapped(359.5) == 359.5)
    }
    #endif
}

extension DelphiColour {
    /// The hex under the host's colour settings.
    public var hexText: String { CanonHost.colourStyle().hex(self) }

    /// The nearest colour name, nil while the host hides names.
    public var nameText: String? { CanonHost.colourStyle().showsNames ? ColourNames.closest(self) : nil }

    /// `format` under the host's colour settings.
    public func text(in format: ColourFormat) -> String { CanonHost.colourStyle().string(self, in: format) }
}
