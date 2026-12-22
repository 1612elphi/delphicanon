import UIKit

/// What the host app supplies to Canon. Set these once at launch; the defaults suit an app without workflows or a bottom band.
public enum CanonHost {
    /// Whether exports go to the host instead of the share sheet. Read inside observation tracking, so an observable source updates share buttons.
    public static var capturesFiles: () -> Bool = { false }
    /// Takes an export instead of the share sheet; returns true when taken.
    public static var captureExport: (_ data: Data, _ filename: String, _ source: UIView?) -> Bool = { _, _, _ in false }
    /// Whether a copy shows the "Copied" toast. VoiceOver reads the confirmation either way.
    public static var showsCopyToast: () -> Bool = { true }
    /// Whether an exported file goes to the Files picker instead of the share sheet.
    public static var savesToFiles: () -> Bool = { false }
    /// How Canon writes colours. Call `ColourFormatSettings.styleChanged()` when the answer changes.
    public static var colourStyle: () -> ColourStyle = { ColourStyle() }
    /// Height a bar floating over the bottom of `controller`'s page covers above the safe area, or nil when none does.
    public static var bandHeight: (_ controller: UIViewController?, _ traits: UITraitCollection) -> CGFloat? = { _, _ in nil }
    /// The host's own image for a symbol name under a symbol configuration, or nil to use the SF Symbol.
    public static var drawnIcon: (_ symbol: String, _ configuration: UIImage.Configuration?) -> UIImage? = { _, _ in nil }
}
