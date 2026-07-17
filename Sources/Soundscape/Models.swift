import Foundation

public enum Sound: String, CaseIterable, Codable, Sendable {
    case brownNoise
    case pinkNoise
    case whiteNoise
    case rain
    case ocean
    case fireplace

    var title: String {
        switch self {
        case .brownNoise: "Brown Noise"
        case .pinkNoise: "Pink Noise"
        case .whiteNoise: "White Noise"
        case .rain: "Rain"
        case .ocean: "Ocean"
        case .fireplace: "Fireplace"
        }
    }

    var recordingName: String? {
        switch self {
        case .rain: "rain"
        case .ocean: "ocean"
        case .fireplace: "fireplace"
        case .brownNoise, .pinkNoise, .whiteNoise: nil
        }
    }
}

public enum PlaybackState: Equatable, Sendable {
    case stopped
    case playing
    case paused
}

struct AppSettings {
    private static let soundKey = "selectedSound"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var sound: Sound {
        get { Sound(rawValue: defaults.string(forKey: Self.soundKey) ?? "") ?? .brownNoise }
        nonmutating set { defaults.set(newValue.rawValue, forKey: Self.soundKey) }
    }
}
