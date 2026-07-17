import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        FileHandle.standardError.write(Data("FAIL: \(message)\n".utf8))
        exit(1)
    }
}

let generator = SoundGenerator(sampleRate: 2_000, duration: 0.25)
for sound in [Sound.brownNoise, .pinkNoise, .whiteNoise] {
    let samples = generator.generate(sound, seed: 42)
    require(samples.count == 500, "\(sound.title) sample count")
    require(samples.allSatisfy(\.isFinite), "\(sound.title) finite samples")
    require(samples.allSatisfy { abs($0) <= 0.821 }, "\(sound.title) bounded samples")
    require(samples.contains { abs($0) > 0.01 }, "\(sound.title) non-silent output")
    require(samples == generator.generate(sound, seed: 42), "\(sound.title) deterministic seed")
}

let suite = "SoundscapeVerification.\(UUID())"
let defaults = UserDefaults(suiteName: suite)!
defer { defaults.removePersistentDomain(forName: suite) }
var settings = AppSettings(defaults: defaults)
require(settings.sound == .brownNoise, "default sound")
settings.sound = .rain
require(settings.sound == .rain, "sound persistence")

for sound in [Sound.rain, .ocean, .fireplace] {
    require(sound.recordingName != nil, "\(sound.title) recording mapping")
}
for duration in SleepDuration.allCases {
    require(duration.interval == Double(duration.rawValue * 60), "\(duration.title) interval")
}
print("Verified 3 noise generators, 3 recording mappings, sleep durations, and settings persistence.")
