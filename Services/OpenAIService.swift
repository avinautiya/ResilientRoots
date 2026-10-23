import Foundation
import UIKit

// MARK: - API Configuration
// Store your OpenAI API key in UserDefaults under "openai_api_key"
// or set it once via OpenAIService.configure(apiKey:)
enum AIConfig {
    static var apiKey: String {
        get { UserDefaults.standard.string(forKey: "openai_api_key") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "openai_api_key") }
    }
    static let model = "gpt-4o-mini"
    static let visionModel = "gpt-4o-mini"  // gpt-4o-mini supports vision
    static let baseURL = "https://api.openai.com/v1"
}

// MARK: - OpenAI Request/Response Types

/// A flexible message content block (text or image_url)
enum MessageContent: Encodable {
    case text(String)
    case imageURL(String, detail: String = "auto")

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .text(let str):
            try container.encode("text", forKey: .type)
            try container.encode(str, forKey: .text)
        case .imageURL(let url, let detail):
            try container.encode("image_url", forKey: .type)
            try container.encode(ImageURLWrapper(url: url, detail: detail), forKey: .imageURL)
        }
    }

    enum CodingKeys: String, CodingKey {
        case type, text
        case imageURL = "image_url"
    }

    struct ImageURLWrapper: Encodable {
        let url: String
        let detail: String
    }
}

struct ChatMessage: Encodable {
    let role: String
    let content: [MessageContent]

    init(role: String, text: String) {
        self.role = role
        self.content = [.text(text)]
    }

    init(role: String, contents: [MessageContent]) {
        self.role = role
        self.content = contents
    }
}

struct OpenAIChatRequest: Encodable {
    let model: String
    let messages: [ChatMessage]
    let maxTokens: Int
    let temperature: Double

    enum CodingKeys: String, CodingKey {
        case model, messages, temperature
        case maxTokens = "max_tokens"
    }
}

struct OpenAIChatResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            let role: String
            let content: String
        }
        let message: Message
    }
    let choices: [Choice]
    let usage: Usage?
}

struct Usage: Codable {
    let promptTokens: Int
    let completionTokens: Int
    let totalTokens: Int

    enum CodingKeys: String, CodingKey {
        case promptTokens = "prompt_tokens"
        case completionTokens = "completion_tokens"
        case totalTokens = "total_tokens"
    }
}

struct OpenAIError: Decodable {
    struct ErrorDetail: Decodable {
        let message: String
        let type: String
        let param: String?
        let code: String?
    }
    let error: ErrorDetail
}

// MARK: - OpenAI Service

class OpenAIService {

    // MARK: Configure API key at startup
    static func configure(apiKey: String) {
        AIConfig.apiKey = apiKey
    }

    private var apiKey: String { AIConfig.apiKey }
    private let baseURL = AIConfig.baseURL

    // MARK: - Core async send

    /// Send a list of ChatMessages and get back a response string.
    func send(messages: [ChatMessage], maxTokens: Int = 1200) async throws -> String {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw OpenAIServiceError.missingAPIKey
        }
        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            throw OpenAIServiceError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60

        let body = OpenAIChatRequest(
            model: AIConfig.model,
            messages: messages,
            maxTokens: maxTokens,
            temperature: 0.7
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw OpenAIServiceError.invalidResponse
        }

        switch http.statusCode {
        case 200:
            let decoded = try JSONDecoder().decode(OpenAIChatResponse.self, from: data)
            guard let text = decoded.choices.first?.message.content else {
                throw OpenAIServiceError.emptyResponse
            }
            return text
        case 401:
            throw OpenAIServiceError.unauthorized
        case 429:
            throw OpenAIServiceError.rateLimited
        default:
            if let errDetail = try? JSONDecoder().decode(OpenAIError.self, from: data) {
                throw OpenAIServiceError.apiError(errDetail.error.message)
            }
            throw OpenAIServiceError.httpError(http.statusCode)
        }
    }

    // MARK: - Text-only completion (callback wrapper for legacy callers)

    func getChatCompletion(prompt: String, completion: @escaping (String?) -> Void) {
        let systemMsg = ChatMessage(role: "system", text: "You are a helpful flood recovery assistant. Always provide practical, actionable advice.")
        let userMsg = ChatMessage(role: "user", text: prompt)

        Task {
            do {
                let result = try await send(messages: [systemMsg, userMsg])
                await MainActor.run { completion(result) }
            } catch {
                print("OpenAI error: \(error)")
                await MainActor.run { completion(nil) }
            }
        }
    }

    // MARK: - Vision: analyze a UIImage for flood damage

    /// Sends an actual image to GPT-4o-mini vision along with an analysis prompt.
    /// Returns structured DamageVisionResult via the completion handler.
    func analyzeFloodDamageImage(
        _ image: UIImage,
        context: String = "",
        completion: @escaping (String?) -> Void
    ) {
        guard let base64 = image.jpegData(compressionQuality: 0.7)?.base64EncodedString() else {
            completion(nil)
            return
        }
        let dataURL = "data:image/jpeg;base64,\(base64)"

        let systemText = """
        You are an expert flood damage assessor. Analyze the image and respond with a structured JSON block.
        Always respond with ONLY valid JSON, no markdown fences, in this exact schema:
        {
          "damageType": "string (e.g. drywall water damage, flooring warp, mold growth, structural crack)",
          "confidence": 0.0–1.0,
          "severity": "minor|moderate|severe|catastrophic",
          "affectedCategories": ["walls","flooring","electrical","plumbing","appliances","basement","roof","mold_remediation"],
          "estimatedCostMin": integer in USD,
          "estimatedCostMax": integer in USD,
          "repairUrgencyHours": integer (0 = immediate, 48 = within 2 days, 168 = within a week),
          "safetyConcerns": ["list of safety issues"],
          "immediateActions": ["list of actions to take now"],
          "reasoning": "1-2 sentence explanation of findings"
        }
        """

        let userContents: [MessageContent] = [
            .text(context.isEmpty ? "Assess flood damage in this image." : context),
            .imageURL(dataURL, detail: "auto")
        ]

        let messages: [ChatMessage] = [
            ChatMessage(role: "system", text: systemText),
            ChatMessage(role: "user", contents: userContents)
        ]

        Task {
            do {
                let result = try await send(messages: messages, maxTokens: 800)
                await MainActor.run { completion(result) }
            } catch {
                print("Vision analysis error: \(error)")
                await MainActor.run { completion(nil) }
            }
        }
    }

    // MARK: - Legacy image-classification text bridge (kept for compatibility)

    func getChatCompletionWithImageClassification(
        imageClassification: String,
        isFloodDamage: Bool,
        completion: @escaping (String?) -> Void
    ) {
        let prompt = """
        FLOOD DAMAGE ASSESSMENT REPORT

        Image Analysis Results:
        - Classification: \(imageClassification)
        - Potential Flood Damage: \(isFloodDamage ? "YES" : "UNCERTAIN")

        As a flood recovery expert, provide a comprehensive assessment including:
        1. Immediate Safety Assessment
        2. Damage Evaluation (severity: minor/moderate/severe)
        3. Recovery Actions
        4. Recommended Tasks using format: ADD TASK: [description] - [priority: high/medium/low]
        """
        getChatCompletion(prompt: prompt, completion: completion)
    }
}

// MARK: - Errors

enum OpenAIServiceError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case invalidResponse
    case emptyResponse
    case unauthorized
    case rateLimited
    case httpError(Int)
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey: return "OpenAI API key is not configured."
        case .invalidURL: return "Invalid API endpoint URL."
        case .invalidResponse: return "Unexpected server response."
        case .emptyResponse: return "The model returned an empty response."
        case .unauthorized: return "Invalid API key — check your OpenAI settings."
        case .rateLimited: return "Rate limit reached. Please wait a moment."
        case .httpError(let code): return "HTTP error \(code)."
        case .apiError(let msg): return msg
        }
    }
}
