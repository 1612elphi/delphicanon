import Combine
import DelphiCore
import Foundation

@MainActor
public final class ColourFormatSettings: ObservableObject {
    public static let shared = ColourFormatSettings()

    @Published public var primaryFormat: ColourFormat {
        didSet { UserDefaults.standard.set(primaryFormat.rawValue, forKey: "colourPrimaryFormat") }
    }
    @Published public var secondaryFormat: ColourFormat {
        didSet { UserDefaults.standard.set(secondaryFormat.rawValue, forKey: "colourSecondaryFormat") }
    }

    private let style = PassthroughSubject<Void, Never>()

    /// A new format or colour style, delivered on the main queue once it can be read.
    public private(set) lazy var changes: AnyPublisher<Void, Never> = $primaryFormat.dropFirst().map { _ in }
        .merge(with: $secondaryFormat.dropFirst().map { _ in }, style)
        .receive(on: DispatchQueue.main)
        .eraseToAnyPublisher()

    /// The host calls this after a change to what `CanonHost.colourStyle` answers.
    public func styleChanged() { style.send() }

    public init() {
        let p = UserDefaults.standard.string(forKey: "colourPrimaryFormat") ?? "hex"
        let s = UserDefaults.standard.string(forKey: "colourSecondaryFormat") ?? "rgb"
        primaryFormat = ColourFormat(rawValue: p) ?? .hex
        secondaryFormat = ColourFormat(rawValue: s) ?? .rgb
    }
}
