import Testing
@testable import PithApp

@Suite("Accessibility permission auto-recovery watcher")
struct AccessibilityPermissionWatcherTests {
    @MainActor
    private final class Harness {
        var trusted = false
        var grantCount = 0
    }

    @MainActor
    @Test("does not start polling when accessibility is already granted")
    func alreadyTrustedNeverPolls() {
        let harness = Harness()
        harness.trusted = true
        let watcher = AccessibilityPermissionWatcher(
            interval: .milliseconds(20),
            isTrusted: { harness.trusted },
            onGranted: { harness.grantCount += 1 }
        )
        watcher.sync()
        #expect(!watcher.isWatching)
        #expect(harness.grantCount == 0)
    }

    @MainActor
    @Test("detects newly granted accessibility trust, notifies once, and stops polling")
    func detectsGrantAndStops() async throws {
        let harness = Harness()
        let watcher = AccessibilityPermissionWatcher(
            interval: .milliseconds(20),
            isTrusted: { harness.trusted },
            onGranted: { harness.grantCount += 1 }
        )
        watcher.sync()
        #expect(watcher.isWatching)
        #expect(harness.grantCount == 0)

        try await Task.sleep(for: .milliseconds(35))
        #expect(harness.grantCount == 0)

        harness.trusted = true
        let deadline = ContinuousClock.now + .seconds(2)
        while harness.grantCount == 0 && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(harness.grantCount == 1)
        #expect(!watcher.isWatching)
    }

    @MainActor
    @Test("stop cancels pending polling cleanly without firing callbacks")
    func stopCancelsPolling() async throws {
        let harness = Harness()
        let watcher = AccessibilityPermissionWatcher(
            interval: .milliseconds(20),
            isTrusted: { harness.trusted },
            onGranted: { harness.grantCount += 1 }
        )
        watcher.sync()
        #expect(watcher.isWatching)
        watcher.stop()
        #expect(!watcher.isWatching)

        harness.trusted = true
        try await Task.sleep(for: .milliseconds(60))
        #expect(harness.grantCount == 0)
    }
}
