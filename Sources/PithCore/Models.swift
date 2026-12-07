import Foundation

public enum DictationMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case dictate
    case rewrite
    case translate
    case ask

    public static let textModes: [Self] = [.dictate, .rewrite, .translate]
    public static let voiceModes: [Self] = [.dictate, .translate, .ask]

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .dictate: "口述"
        case .rewrite: "润色"
        case .translate: "翻译"
        case .ask: "问任何问题"
        }
    }

    public var systemInstruction: String {
        switch self {
        case .dictate:
            "整理口述原文：准确保留原意，只删除明显的口头填充词并修正标点。只输出整理后的文本。"
        case .rewrite:
            "润色口述原文：使现有内容清晰、自然、简洁，不添加事实，不扩写成新的内容。只输出润色后的文本。"
        case .translate:
            "将用户口述内容翻译成简体中文，保留语气和专有名词。只输出译文，不要解释。"
        case .ask:
            "根据用户的口述要求编辑选中文字或回答问题。"
        }
    }
}

public enum SessionPhase: Equatable, Sendable {
    case idle
    case requestingPermission
    case recording
    case processing
    case inserting
    case completed
    case failed(String)

    public var isActive: Bool {
        switch self {
        case .requestingPermission, .recording, .processing, .inserting: true
        case .idle, .completed, .failed: false
        }
    }

    public var canStart: Bool { !isActive }
}

public enum TranscriptionSource: String, CaseIterable, Codable, Identifiable, Sendable {
    case api, system
    public var id: String { rawValue }
    public var title: String { self == .system ? "macOS 系统语音识别" : "API 语音转写" }
}

public enum ThinkingMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case automatic
    case disabled
    case modelDefault

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .automatic: "自动（DeepSeek 禁用思考）"
        case .disabled: "始终禁用思考（降低延迟）"
        case .modelDefault: "使用模型默认设置"
        }
    }
}

public struct SpeechLocaleOption: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String

    public init(id: String, title: String) {
        self.id = id
        self.title = title
    }
}

public struct ProviderPreset: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let configuration: ProviderConfiguration

    public init(id: String, title: String, subtitle: String, configuration: ProviderConfiguration) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.configuration = configuration
    }
}

public struct ProviderConfiguration: Codable, Equatable, Sendable {
    public static let supportedSpeechLocales: [SpeechLocaleOption] = [
        .init(id: "zh-CN", title: "普通话（中国大陆）"),
        .init(id: "zh-TW", title: "國語（台灣）"),
        .init(id: "zh-HK", title: "粵語（香港）"),
        .init(id: "en-US", title: "English (US)"),
        .init(id: "en-GB", title: "English (UK)"),
        .init(id: "ja-JP", title: "日本語"),
        .init(id: "ko-KR", title: "한국어"),
        .init(id: "fr-FR", title: "Français"),
        .init(id: "de-DE", title: "Deutsch"),
        .init(id: "es-ES", title: "Español"),
    ]

    public static let presets: [ProviderPreset] = [
        .init(
            id: "deepseek-system",
            title: "DeepSeek + 系统语音识别",
            subtitle: "只需 DeepSeek API Key，音频由 macOS 识别",
            configuration: ProviderConfiguration(
                baseURL: "https://api.deepseek.com",
                transcriptionModel: "gpt-4o-mini-transcribe",
                textModel: "deepseek-chat",
                transcriptionSource: .system,
                speechLocale: "zh-CN",
                transcriptionBaseURL: "",
                thinkingMode: .automatic
            )
        ),
        .init(
            id: "openai-all-in-one",
            title: "OpenAI 一体化",
            subtitle: "单 Key 同时完成 API 转写与文本整理",
            configuration: ProviderConfiguration(
                baseURL: "https://api.openai.com/v1",
                transcriptionModel: "gpt-4o-mini-transcribe",
                textModel: "gpt-4.1-mini",
                transcriptionSource: .api,
                speechLocale: "zh-CN",
                transcriptionBaseURL: "",
                thinkingMode: .modelDefault
            )
        ),
        .init(
            id: "groq-asr-deepseek-text",
            title: "Groq 转写 + DeepSeek 文本",
            subtitle: "独立高速 Whisper API 转写，DeepSeek 整理文本",
            configuration: ProviderConfiguration(
                baseURL: "https://api.deepseek.com",
                transcriptionModel: "whisper-large-v3-turbo",
                textModel: "deepseek-chat",
                transcriptionSource: .api,
                speechLocale: "zh-CN",
                transcriptionBaseURL: "https://api.groq.com/openai/v1",
                thinkingMode: .automatic
            )
        ),
    ]

    public var baseURL: String
    public var transcriptionModel: String
    public var textModel: String
    public var transcriptionSource: TranscriptionSource
    public var speechLocale: String
    /// Optional independent endpoint for POST /audio/transcriptions. Empty reuses `baseURL`.
    public var transcriptionBaseURL: String
    public var thinkingMode: ThinkingMode

    public init(
        baseURL: String = "https://api.openai.com/v1",
        transcriptionModel: String = "gpt-4o-mini-transcribe",
        textModel: String = "gpt-4.1-mini",
        transcriptionSource: TranscriptionSource = .api,
        speechLocale: String = "zh-CN",
        transcriptionBaseURL: String = "",
        thinkingMode: ThinkingMode = .automatic
    ) {
        self.baseURL = baseURL
        self.transcriptionModel = transcriptionModel
        self.textModel = textModel
        self.transcriptionSource = transcriptionSource
        self.speechLocale = speechLocale
        self.transcriptionBaseURL = transcriptionBaseURL
        self.thinkingMode = thinkingMode
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        baseURL = try values.decode(String.self, forKey: .baseURL)
        transcriptionModel = try values.decode(String.self, forKey: .transcriptionModel)
        textModel = try values.decode(String.self, forKey: .textModel)
        transcriptionSource = try values.decodeIfPresent(TranscriptionSource.self, forKey: .transcriptionSource) ?? .api
        speechLocale = try values.decodeIfPresent(String.self, forKey: .speechLocale) ?? "zh-CN"
        transcriptionBaseURL = try values.decodeIfPresent(String.self, forKey: .transcriptionBaseURL) ?? ""
        thinkingMode = try values.decodeIfPresent(ThinkingMode.self, forKey: .thinkingMode) ?? .automatic
    }

    public var usesSeparateTranscriptionEndpoint: Bool {
        !transcriptionBaseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public func validatedBaseURL() throws -> URL {
        try Self.validateURLString(baseURL, label: "API 地址")
    }

    public func validatedTranscriptionBaseURL() throws -> URL {
        let trimmed = transcriptionBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return try validatedBaseURL() }
        return try Self.validateURLString(trimmed, label: "转写 API 地址")
    }

    public func shouldDisableThinking(for url: URL) -> Bool {
        switch thinkingMode {
        case .automatic: url.host?.lowercased() == "api.deepseek.com"
        case .disabled: true
        case .modelDefault: false
        }
    }

    private static func validateURLString(_ rawValue: String, label: String) throws -> URL {
        guard let url = URL(string: rawValue.trimmingCharacters(in: .whitespacesAndNewlines)),
              let scheme = url.scheme?.lowercased(),
              ["https", "http"].contains(scheme),
              url.host != nil,
              url.query == nil,
              url.fragment == nil else {
            throw PithError.invalidConfiguration("\(label)必须是有效的 HTTP 或 HTTPS URL。")
        }
        return url
    }
}

public struct ProviderResult: Equatable, Sendable {
    public let transcription: String
    public let text: String
    public let refinementWarning: String?

    public init(transcription: String, text: String, refinementWarning: String? = nil) {
        self.transcription = transcription
        self.text = text
        self.refinementWarning = refinementWarning
    }
}

public struct PithContext: Equatable, Sendable {
    public let appName: String?
    public let bundleIdentifier: String?

    public init(appName: String? = nil, bundleIdentifier: String? = nil) {
        self.appName = appName
        self.bundleIdentifier = bundleIdentifier
    }
}

public enum PithError: LocalizedError, Equatable {
    case invalidConfiguration(String)
    case missingAPIKey
    case invalidResponse
    case provider(String)
    case recording(String)
    case permissionDenied(String)
    case insertion(String)

    public var errorDescription: String? {
        switch self {
        case let .invalidConfiguration(message), let .provider(message),
             let .recording(message), let .permissionDenied(message), let .insertion(message):
            message
        case .missingAPIKey:
            "请先在设置中填写 API Key。"
        case .invalidResponse:
            "API 返回了无法识别的响应。"
        }
    }
}

public enum ContextPolicy {
    public static let defaultBlockedBundlePrefixes = [
        "com.1password.", "com.agilebits.onepassword", "com.apple.keychainaccess",
        "com.apple.Terminal", "com.googlecode.iterm2", "com.bank.",
    ]

    public static func shouldBlock(bundleIdentifier: String?, additionalPrefixes: [String] = []) -> Bool {
        guard let bundleIdentifier else { return true }
        let normalized = bundleIdentifier.lowercased()
        return (defaultBlockedBundlePrefixes + additionalPrefixes)
            .contains { normalized.hasPrefix($0.lowercased()) }
    }

    public static func limited(_ value: String?, maximumCharacters: Int = 500) -> String? {
        guard let value, maximumCharacters > 0 else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(maximumCharacters))
    }
}
