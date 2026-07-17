import Foundation

enum SleepDuration: Int, CaseIterable, Sendable {
    case fifteenMinutes = 15
    case thirtyMinutes = 30
    case oneHour = 60

    var title: String {
        switch self {
        case .fifteenMinutes: "15 Minutes"
        case .thirtyMinutes: "30 Minutes"
        case .oneHour: "1 Hour"
        }
    }

    var interval: TimeInterval {
        TimeInterval(rawValue * 60)
    }
}

@MainActor
final class SleepTimer {
    private var timer: Timer?
    private(set) var duration: SleepDuration?
    var onExpire: (() -> Void)?

    func start(_ duration: SleepDuration) {
        cancel()
        self.duration = duration
        let timer = Timer(timeInterval: duration.interval, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.expire() }
        }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func cancel() {
        timer?.invalidate()
        timer = nil
        duration = nil
    }

    private func expire() {
        timer = nil
        duration = nil
        onExpire?()
    }
}
