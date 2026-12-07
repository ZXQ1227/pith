import Foundation

/// Outcome of validating a finished recording before spending speech-recognition or LLM quota.
public enum RecordingValidation: Equatable, Sendable {
    case valid
    case tooShort
    case silent
}

/// Centralized thresholds preventing accidental Fn double-taps, muted-mic uploads, and runaway recordings.
public enum RecordingGuard {
    public static let minimumDuration: TimeInterval = 0.35
    public static let maximumDuration: TimeInterval = 300
    public static let warningRemainingDuration: TimeInterval = 30
    /// Corresponds to roughly -59.5 dB on the -60..0 dB meter scale; only catches dead/muted inputs.
    public static let minimumAudiblePeakLevel: Double = 0.008

    public static func validate(duration: TimeInterval, peakLevel: Double, hasSampled: Bool) -> RecordingValidation {
        guard duration >= minimumDuration else { return .tooShort }
        if hasSampled, peakLevel < minimumAudiblePeakLevel {
            return .silent
        }
        return .valid
    }

    public static func reachedMaximumDuration(_ duration: TimeInterval) -> Bool {
        duration >= maximumDuration
    }

    public static func isApproachingLimit(_ duration: TimeInterval) -> Bool {
        duration >= (maximumDuration - warningRemainingDuration)
    }
}
