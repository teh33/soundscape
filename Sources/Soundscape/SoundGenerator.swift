import Foundation

struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58476D1CE4E5B9
        value = (value ^ (value >> 27)) &* 0x94D049BB133111EB
        return value ^ (value >> 31)
    }

    mutating func sample() -> Float {
        Float.random(in: -1...1, using: &self)
    }
}

struct SoundGenerator {
    let sampleRate: Double
    let duration: Double

    init(sampleRate: Double = 44_100, duration: Double = 16) {
        self.sampleRate = sampleRate
        self.duration = duration
    }

    func generate(_ sound: Sound, seed: UInt64 = 1) -> [Float] {
        let count = max(1, Int(sampleRate * duration))
        var random = SeededRandom(seed: seed)
        var samples: [Float]
        switch sound {
        case .whiteNoise: samples = white(count, random: &random)
        case .pinkNoise: samples = pink(count, random: &random)
        case .brownNoise: samples = brown(count, random: &random)
        case .rain: samples = rain(count, random: &random)
        case .ocean: samples = ocean(count, random: &random)
        case .fireplace: samples = fireplace(count, random: &random)
        }
        removeDC(&samples)
        normalize(&samples, peak: 0.82)
        softenSeam(&samples)
        return samples
    }

    private func white(_ count: Int, random: inout SeededRandom) -> [Float] {
        (0..<count).map { _ in random.sample() }
    }

    private func pink(_ count: Int, random: inout SeededRandom) -> [Float] {
        var rows = Array(repeating: Float.zero, count: 12)
        return (0..<count).map { index in
            let changed = min(index.trailingZeroBitCount, rows.count - 1)
            rows[changed] = random.sample()
            return (rows.reduce(0, +) + random.sample()) / Float(rows.count + 1)
        }
    }

    private func brown(_ count: Int, random: inout SeededRandom) -> [Float] {
        var value: Float = 0
        return (0..<count).map { _ in
            value = min(max(value + random.sample() * 0.018, -1), 1)
            value *= 0.998
            return value
        }
    }

    private func rain(_ count: Int, random: inout SeededRandom) -> [Float] {
        var previous: Float = 0
        var drop: Float = 0
        return (0..<count).map { _ in
            let noise = random.sample()
            let hiss = noise - previous * 0.72
            previous = noise
            if random.next() % UInt64(max(1, Int(sampleRate / 18))) == 0 { drop = 1 }
            drop *= 0.994
            return hiss * 0.34 + drop * random.sample() * 0.65
        }
    }

    private func ocean(_ count: Int, random: inout SeededRandom) -> [Float] {
        var smooth: Float = 0
        return (0..<count).map { index in
            smooth += (random.sample() - smooth) * 0.025
            let time = Double(index) / sampleRate
            let swell = 0.3 + 0.7 * pow(0.5 + 0.5 * sin(time * .pi / 3), 2)
            return smooth * Float(swell)
        }
    }

    private func fireplace(_ count: Int, random: inout SeededRandom) -> [Float] {
        var low: Float = 0
        var crackle: Float = 0
        return (0..<count).map { _ in
            low += (random.sample() - low) * 0.008
            if random.next() % UInt64(max(1, Int(sampleRate / 9))) == 0 {
                crackle = random.sample()
            }
            crackle *= 0.975
            return low * 0.55 + crackle * 0.8
        }
    }

    private func removeDC(_ samples: inout [Float]) {
        let mean = samples.reduce(0, +) / Float(samples.count)
        for index in samples.indices { samples[index] -= mean }
    }

    private func normalize(_ samples: inout [Float], peak: Float) {
        guard let maximum = samples.lazy.map({ abs($0) }).max(), maximum > 0 else { return }
        let gain = peak / maximum
        for index in samples.indices { samples[index] *= gain }
    }

    private func softenSeam(_ samples: inout [Float]) {
        let blendCount = min(Int(sampleRate * 0.15), samples.count / 4)
        guard blendCount > 1 else { return }
        for offset in 0..<blendCount {
            let endIndex = samples.count - blendCount + offset
            let mix = Float(offset) / Float(blendCount - 1)
            samples[endIndex] = samples[endIndex] * (1 - mix) + samples[offset] * mix
        }
    }
}
