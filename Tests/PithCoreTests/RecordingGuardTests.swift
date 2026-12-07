import PithCore
import Testing

@Suite("Recording guard and language badges")
struct RecordingGuardTests {
    @Test("rejects accidental sub-threshold taps without classifying them as microphone errors")
    func tooShortRejected() {
        #expect(RecordingGuard.validate(duration: 0, peakLevel: 0.5, hasSampled: true) == .tooShort)
        #expect(RecordingGuard.validate(duration: 0.34, peakLevel: 0.4, hasSampled: true) == .tooShort)
        #expect(RecordingGuard.validate(duration: 0.35, peakLevel: 0.1, hasSampled: true) == .valid)
    }

    @Test("detects muted or completely silent microphones while allowing quiet speech")
    func silenceDetection() {
        #expect(RecordingGuard.validate(duration: 1.2, peakLevel: 0.0, hasSampled: true) == .silent)
        #expect(RecordingGuard.validate(duration: 1.2, peakLevel: 0.005, hasSampled: true) == .silent)
        // Unsampled recordings are never falsely rejected as silent.
        #expect(RecordingGuard.validate(duration: 1.2, peakLevel: 0.0, hasSampled: false) == .valid)
        // Quiet speech well above digital floor passes cleanly.
        #expect(RecordingGuard.validate(duration: 1.2, peakLevel: 0.02, hasSampled: true) == .valid)
    }

    @Test("tracks approaching and reached maximum recording duration")
    func durationLimits() {
        #expect(!RecordingGuard.isApproachingLimit(269))
        #expect(RecordingGuard.isApproachingLimit(270))
        #expect(!RecordingGuard.reachedMaximumDuration(299.9))
        #expect(RecordingGuard.reachedMaximumDuration(300))
    }

    @Test("every output language provides a compact short code for the recording capsule")
    func outputLanguageShortCodes() {
        for language in OutputLanguage.allCases {
            #expect(!language.shortCode.isEmpty)
            #expect(language.shortCode.count <= 4)
        }
        #expect(OutputLanguage.english.shortCode == "EN")
        #expect(OutputLanguage.simplifiedChinese.shortCode == "简中")
    }
}
