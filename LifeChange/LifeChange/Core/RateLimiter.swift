import Foundation

actor RateLimiter {
    private let minimumInterval: TimeInterval
    private var lastCall: Date?

    init(minimumInterval: TimeInterval) {
        self.minimumInterval = minimumInterval
    }

    func wait() async {
        if let lastCall {
            let elapsed = Date().timeIntervalSince(lastCall)
            let remaining = minimumInterval - elapsed
            if remaining > 0 {
                let nanos = UInt64(remaining * 1_000_000_000)
                try? await Task.sleep(nanoseconds: nanos)
            }
        }
        lastCall = Date()
    }
}
