import ApplicationServices
import Foundation

/// Polls Accessibility trust only while permission is missing, then automatically stops once granted.
@MainActor
final class AccessibilityPermissionWatcher {
    static let defaultInterval: Duration = .seconds(2)

    private let isTrusted: @MainActor () -> Bool
    private let interval: Duration
    private let onGranted: @MainActor () -> Void
    private var task: Task<Void, Never>?

    var isWatching: Bool { task != nil }

    init(
        interval: Duration = defaultInterval,
        isTrusted: @escaping @MainActor () -> Bool = { AXIsProcessTrusted() },
        onGranted: @escaping @MainActor () -> Void
    ) {
        self.interval = interval
        self.isTrusted = isTrusted
        self.onGranted = onGranted
    }

    isolated deinit { stop() }

    /// Starts watching if permission is currently denied; stops immediately if already granted.
    func sync() {
        if isTrusted() {
            stop()
            return
        }
        guard task == nil else { return }
        task = Task { [weak self, interval] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: interval)
                } catch {
                    return
                }
                guard let self, !Task.isCancelled else { return }
                if self.isTrusted() {
                    self.task = nil
                    self.onGranted()
                    return
                }
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }
}
