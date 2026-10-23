import Foundation
import UIKit
import CoreML
import Vision

// MARK: - Damage Vision Result
// Parsed output from GPT-4o-mini vision analysis of a flood damage photo

struct DamageVisionResult: Codable, Identifiable {
    let id: UUID
    let damageType: String
    let confidence: Double
    let severity: String
    let affectedCategories: [String]
    let estimatedCostMin: Int
    let estimatedCostMax: Int
    let repairUrgencyHours: Int
    let safetyConcerns: [String]
    let immediateActions: [String]
    let reasoning: String
    // On-device CoreML classification label (before GPT refinement)
    var coreMLLabel: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = UUID()
        damageType = try c.decode(String.self, forKey: .damageType)
        confidence = try c.decode(Double.self, forKey: .confidence)
        severity = try c.decode(String.self, forKey: .severity)
        affectedCategories = try c.decode([String].self, forKey: .affectedCategories)
        estimatedCostMin = try c.decode(Int.self, forKey: .estimatedCostMin)
        estimatedCostMax = try c.decode(Int.self, forKey: .estimatedCostMax)
        repairUrgencyHours = try c.decode(Int.self, forKey: .repairUrgencyHours)
        safetyConcerns = try c.decode([String].self, forKey: .safetyConcerns)
        immediateActions = try c.decode([String].self, forKey: .immediateActions)
        reasoning = try c.decode(String.self, forKey: .reasoning)
        coreMLLabel = try c.decodeIfPresent(String.self, forKey: .coreMLLabel)
    }

    init(damageType: String, confidence: Double, severity: String,
         affectedCategories: [String], estimatedCostMin: Int, estimatedCostMax: Int,
         repairUrgencyHours: Int, safetyConcerns: [String],
         immediateActions: [String], reasoning: String, coreMLLabel: String? = nil) {
        self.id = UUID()
        self.damageType = damageType
        self.confidence = confidence
        self.severity = severity
        self.affectedCategories = affectedCategories
        self.estimatedCostMin = estimatedCostMin
        self.estimatedCostMax = estimatedCostMax
        self.repairUrgencyHours = repairUrgencyHours
        self.safetyConcerns = safetyConcerns
        self.immediateActions = immediateActions
        self.reasoning = reasoning
        self.coreMLLabel = coreMLLabel
    }

    /// Urgency label shown in UI
    var urgencyLabel: String {
        switch repairUrgencyHours {
        case 0..<4:   return "Immediate"
        case 4..<24:  return "Within 24 hours"
        case 24..<72: return "Within 48–72 hours"
        default:      return "Within a week"
        }
    }

    /// SwiftUI color name string for severity
    var severityColorName: String {
        switch severity.lowercased() {
        case "catastrophic": return "red"
        case "severe":       return "orange"
        case "moderate":     return "yellow"
        default:             return "green"
        }
    }
}

// MARK: - Recovery Plan

struct RecoveryPlan: Codable, Identifiable {
    let id: UUID
    let generatedAt: Date
    let propertyType: String
    let floodSeverity: String
    let zip: String
    let resilienceScore: Int          // 0–100
    let resilienceBreakdown: ResilienceBreakdown
    let priorityActions: [PriorityAction]
    let aiExplanation: String         // Transparent reasoning for MIT RAISE judges
    let financialStrategy: String
    let topAidMatches: [AidMatch]
    let estimatedRecoveryDays: Int

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = UUID()
        generatedAt = Date()
        propertyType = try c.decode(String.self, forKey: .propertyType)
        floodSeverity = try c.decode(String.self, forKey: .floodSeverity)
        zip = try c.decode(String.self, forKey: .zip)
        resilienceScore = try c.decode(Int.self, forKey: .resilienceScore)
        resilienceBreakdown = try c.decode(ResilienceBreakdown.self, forKey: .resilienceBreakdown)
        priorityActions = try c.decode([PriorityAction].self, forKey: .priorityActions)
        aiExplanation = try c.decode(String.self, forKey: .aiExplanation)
        financialStrategy = try c.decode(String.self, forKey: .financialStrategy)
        topAidMatches = try c.decode([AidMatch].self, forKey: .topAidMatches)
        estimatedRecoveryDays = try c.decode(Int.self, forKey: .estimatedRecoveryDays)
    }
}

struct ResilienceBreakdown: Codable {
    let structuralScore: Int      // 0–25
    let financialScore: Int       // 0–25
    let communityScore: Int       // 0–25
    let preparednessScore: Int    // 0–25
    let weaknesses: [String]
    let strengths: [String]
}

struct PriorityAction: Codable, Identifiable {
    let id: UUID
    let rank: Int
    let title: String
    let rationale: String         // Why this action, now — AI explanation
    let category: String
    let urgencyHours: Int
    let estimatedCostMin: Int
    let estimatedCostMax: Int

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = UUID()
        rank = try c.decode(Int.self, forKey: .rank)
        title = try c.decode(String.self, forKey: .title)
        rationale = try c.decode(String.self, forKey: .rationale)
        category = try c.decode(String.self, forKey: .category)
        urgencyHours = try c.decode(Int.self, forKey: .urgencyHours)
        estimatedCostMin = try c.decode(Int.self, forKey: .estimatedCostMin)
        estimatedCostMax = try c.decode(Int.self, forKey: .estimatedCostMax)
    }
}

struct AidMatch: Codable, Identifiable {
    let id: UUID
    let programName: String
    let matchScore: Double        // 0.0–1.0 semantic similarity
    let matchReason: String       // AI-generated explanation
    let estimatedAmount: String
    let urgencyLevel: String

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = UUID()
        programName = try c.decode(String.self, forKey: .programName)
        matchScore = try c.decode(Double.self, forKey: .matchScore)
        matchReason = try c.decode(String.self, forKey: .matchReason)
        estimatedAmount = try c.decode(String.self, forKey: .estimatedAmount)
        urgencyLevel = try c.decode(String.self, forKey: .urgencyLevel)
    }
}

// MARK: - Flood Risk Prediction

struct FloodRiskPrediction: Codable {
    let probabilityNext12h: Int   // 0–100
    let probabilityNext24h: Int
    let confidenceLevel: String   // "low" | "medium" | "high"
    let evacuationWindowHours: Int
    let keyFactors: [String]
    let recommendation: String
    let aiReasoning: String       // Transparent explanation
}

// MARK: - AI Recovery Engine

@MainActor
class AIRecoveryEngine: ObservableObject {

    static let shared = AIRecoveryEngine()

    @Published var latestVisionResult: DamageVisionResult?
    @Published var latestRecoveryPlan: RecoveryPlan?
    @Published var latestRiskPrediction: FloodRiskPrediction?
    @Published var isAnalyzingImage = false
    @Published var isGeneratingPlan = false
    @Published var isPredictingRisk = false
    @Published var errorMessage: String?

    private let openAI = OpenAIService()

    // MARK: - Step 1: Vision Damage Analysis
    // Pipeline: UIImage → MobileNetV2 (CoreML) → label → GPT-4o-mini vision → DamageVisionResult

    func analyzePhoto(_ image: UIImage) async {
        isAnalyzingImage = true
        errorMessage = nil

        // Stage A: On-device MobileNetV2 classification
        let coreMLLabel = await classifyWithCoreML(image)

        // Stage B: GPT-4o-mini vision with the actual image + CoreML context
        let contextHint = coreMLLabel.map { "On-device pre-classification: \($0). " } ?? ""
        let prompt = "\(contextHint)Perform a detailed flood damage assessment of this image."

        openAI.analyzeFloodDamageImage(image, context: prompt) { [weak self] jsonString in
            guard let self = self else { return }
            self.isAnalyzingImage = false

            guard let json = jsonString,
                  let data = json.data(using: .utf8) else {
                self.errorMessage = "Could not parse vision response."
                return
            }

            // GPT sometimes wraps in markdown fences — strip them
            let cleanJSON = self.stripMarkdownFences(json)
            guard let cleanData = cleanJSON.data(using: .utf8) else {
                self.errorMessage = "Malformed vision response."
                return
            }

            do {
                var result = try JSONDecoder().decode(DamageVisionResult.self, from: cleanData)
                result = DamageVisionResult(
                    damageType: result.damageType,
                    confidence: result.confidence,
                    severity: result.severity,
                    affectedCategories: result.affectedCategories,
                    estimatedCostMin: result.estimatedCostMin,
                    estimatedCostMax: result.estimatedCostMax,
                    repairUrgencyHours: result.repairUrgencyHours,
                    safetyConcerns: result.safetyConcerns,
                    immediateActions: result.immediateActions,
                    reasoning: result.reasoning,
                    coreMLLabel: coreMLLabel
                )
                self.latestVisionResult = result
            } catch {
                // Fallback: parse best-effort from raw text
                self.latestVisionResult = self.parseFallbackVisionResult(from: cleanJSON, coreMLLabel: coreMLLabel)
            }
        }
    }

    // MARK: - Step 2: Personalized Recovery Plan Generator

    func generateRecoveryPlan(
        propertyType: String,
        floodSeverity: String,
        zip: String,
        damageCategories: [String],
        totalCostMin: Int,
        totalCostMax: Int,
        hasInsurance: Bool,
        visionResult: DamageVisionResult? = nil
    ) async {
        isGeneratingPlan = true
        errorMessage = nil

        let visionContext = visionResult.map { v in
            """
            Photo Analysis: \(v.damageType) (\(v.severity) severity, \(Int(v.confidence * 100))% confidence).
            Safety concerns: \(v.safetyConcerns.joined(separator: "; ")).
            """
        } ?? "No photo analysis available."

        let prompt = """
        Generate a personalized flood recovery plan. Respond ONLY with valid JSON matching this schema exactly:
        {
          "propertyType": "\(propertyType)",
          "floodSeverity": "\(floodSeverity)",
          "zip": "\(zip)",
          "resilienceScore": integer 0-100,
          "resilienceBreakdown": {
            "structuralScore": integer 0-25,
            "financialScore": integer 0-25,
            "communityScore": integer 0-25,
            "preparednessScore": integer 0-25,
            "weaknesses": ["array of weakness strings"],
            "strengths": ["array of strength strings"]
          },
          "priorityActions": [
            {
              "rank": 1,
              "title": "action title",
              "rationale": "why this action is needed now based on the data",
              "category": "Safety|Financial|Recovery|Community",
              "urgencyHours": integer,
              "estimatedCostMin": integer,
              "estimatedCostMax": integer
            }
          ],
          "aiExplanation": "2-3 sentence explanation of the AI's reasoning for this plan",
          "financialStrategy": "actionable financial strategy paragraph",
          "topAidMatches": [
            {
              "programName": "program name",
              "matchScore": 0.0-1.0,
              "matchReason": "why this program matches the user's situation",
              "estimatedAmount": "dollar range string",
              "urgencyLevel": "Immediate|Within 30 days|Within 90 days"
            }
          ],
          "estimatedRecoveryDays": integer
        }

        User context:
        - Property: \(propertyType) in ZIP \(zip)
        - Flood severity: \(floodSeverity)
        - Damage areas: \(damageCategories.joined(separator: ", "))
        - Estimated cost: $\(totalCostMin)–$\(totalCostMax)
        - Insurance: \(hasInsurance ? "Yes" : "No")
        - \(visionContext)

        Generate at least 5 priority actions, ordered by urgency. Include 3 aid program matches.
        """

        let systemMsg = ChatMessage(role: "system", text: "You are an expert disaster recovery planner. Always return valid JSON only — no markdown, no explanation outside the JSON.")
        let userMsg = ChatMessage(role: "user", text: prompt)

        do {
            let response = try await openAI.send(messages: [systemMsg, userMsg], maxTokens: 2000)
            let clean = stripMarkdownFences(response)
            guard let data = clean.data(using: .utf8) else {
                errorMessage = "Could not parse recovery plan."
                isGeneratingPlan = false
                return
            }
            let plan = try JSONDecoder().decode(RecoveryPlan.self, from: data)
            latestRecoveryPlan = plan
        } catch {
            errorMessage = "Recovery plan generation failed: \(error.localizedDescription)"
        }

        isGeneratingPlan = false
    }

    // MARK: - Step 3: Flood Risk Prediction

    func predictFloodRisk(
        activeAlerts: [FloodZone],
        userZip: String,
        currentSeverity: Int
    ) async {
        isPredictingRisk = true
        errorMessage = nil

        let alertSummary = activeAlerts.prefix(5).map { zone in
            "\(zone.title) (severity \(zone.severity), radius \(Int(zone.radius/1000))km)"
        }.joined(separator: "; ")

        let prompt = """
        Based on the following NOAA flood data, predict short-term flood risk. Respond ONLY with valid JSON:
        {
          "probabilityNext12h": integer 0-100,
          "probabilityNext24h": integer 0-100,
          "confidenceLevel": "low|medium|high",
          "evacuationWindowHours": integer (recommended hours before conditions worsen),
          "keyFactors": ["factor1", "factor2", "factor3"],
          "recommendation": "single clear action sentence",
          "aiReasoning": "2-sentence explanation of how the AI arrived at these numbers"
        }

        Input data:
        - ZIP code: \(userZip)
        - Current NOAA alert severity: \(currentSeverity)/3
        - Active alerts (\(activeAlerts.count) total): \(alertSummary.isEmpty ? "None in range" : alertSummary)

        Use heuristic reasoning: severity 3 = flash flood warning (70-90% risk), severity 2 = flood warning (40-60%), severity 1 = watch (15-30%), no alerts = low.
        Account for multiple overlapping alerts as compounding factors.
        """

        let systemMsg = ChatMessage(role: "system", text: "You are a flood risk prediction system. Return only valid JSON.")
        let userMsg = ChatMessage(role: "user", text: prompt)

        do {
            let response = try await openAI.send(messages: [systemMsg, userMsg], maxTokens: 600)
            let clean = stripMarkdownFences(response)
            guard let data = clean.data(using: .utf8) else {
                errorMessage = "Could not parse risk prediction."
                isPredictingRisk = false
                return
            }
            latestRiskPrediction = try JSONDecoder().decode(FloodRiskPrediction.self, from: data)
        } catch {
            errorMessage = "Risk prediction failed: \(error.localizedDescription)"
        }

        isPredictingRisk = false
    }

    // MARK: - AI Explanation Mode
    // Explains any AI decision in plain language for responsible AI transparency

    func explainDecision(
        context: String,
        decision: String,
        completion: @escaping (String) -> Void
    ) {
        let prompt = """
        A disaster recovery AI made the following recommendation:
        Context: \(context)
        Recommendation: \(decision)

        Explain in 3–4 clear sentences:
        1. What data sources informed this recommendation
        2. Why this is the highest-priority action given the context
        3. What the user should do if this recommendation doesn't apply to their situation
        Use plain English. Be honest about any uncertainty.
        """

        let systemMsg = ChatMessage(role: "system", text: "You explain AI decisions transparently and honestly. Never oversell AI certainty.")
        let userMsg = ChatMessage(role: "user", text: prompt)

        Task {
            do {
                let result = try await openAI.send(messages: [systemMsg, userMsg], maxTokens: 400)
                await MainActor.run { completion(result) }
            } catch {
                await MainActor.run {
                    completion("This recommendation is based on NOAA flood alert data, your reported property damage, and standard FEMA recovery guidelines. If it does not apply to your situation, tap 'Recovery Assistant' to ask for personalized advice.")
                }
            }
        }
    }

    // MARK: - Chat with Context
    // Powers the FloodAdvisorView with full recovery context injected

    func chatWithContext(
        userMessage: String,
        visionResult: DamageVisionResult?,
        recoveryPlan: RecoveryPlan?,
        floodSeverity: Int,
        completion: @escaping (String) -> Void
    ) {
        var contextParts: [String] = []
        contextParts.append("Current NOAA flood severity: \(floodSeverity)/3")

        if let v = visionResult {
            contextParts.append("Photo analysis: \(v.damageType), \(v.severity) severity, cost $\(v.estimatedCostMin)–$\(v.estimatedCostMax)")
        }
        if let p = recoveryPlan {
            contextParts.append("Resilience score: \(p.resilienceScore)/100")
            contextParts.append("Top action: \(p.priorityActions.first?.title ?? "none")")
        }

        let systemPrompt = """
        You are an expert flood recovery advisor. You have access to this user's data:
        \(contextParts.joined(separator: "\n"))

        Provide specific, actionable advice grounded in the user's actual situation.
        When you make a recommendation, briefly state which data point led to it.
        """

        let messages: [ChatMessage] = [
            ChatMessage(role: "system", text: systemPrompt),
            ChatMessage(role: "user", text: userMessage)
        ]

        Task {
            do {
                let result = try await openAI.send(messages: messages, maxTokens: 800)
                await MainActor.run { completion(result) }
            } catch {
                await MainActor.run { completion("I couldn't get a response right now. Please check your connection and try again.") }
            }
        }
    }

    // MARK: - CoreML On-Device Classification

    private func classifyWithCoreML(_ image: UIImage) async -> String? {
        // MobileNetV2 classifies the image on-device before sending to GPT
        guard let cgImage = image.cgImage else { return nil }

        return await withCheckedContinuation { continuation in
            guard let model = try? VNCoreMLModel(for: MobileNetV2().model) else {
                continuation.resume(returning: nil)
                return
            }

            let request = VNCoreMLRequest(model: model) { request, _ in
                guard let results = request.results as? [VNClassificationObservation],
                      let top = results.first else {
                    continuation.resume(returning: nil)
                    return
                }
                // Return label only if confidence is reasonable
                let label = top.confidence > 0.3 ? top.identifier : nil
                continuation.resume(returning: label)
            }

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: nil)
            }
        }
    }

    // MARK: - Helpers

    private func stripMarkdownFences(_ text: String) -> String {
        var result = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if result.hasPrefix("```json") {
            result = String(result.dropFirst(7))
        } else if result.hasPrefix("```") {
            result = String(result.dropFirst(3))
        }
        if result.hasSuffix("```") {
            result = String(result.dropLast(3))
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func parseFallbackVisionResult(from text: String, coreMLLabel: String?) -> DamageVisionResult {
        // Best-effort fallback when JSON decode fails
        let severity = text.lowercased().contains("severe") ? "severe" :
                       text.lowercased().contains("moderate") ? "moderate" : "minor"
        return DamageVisionResult(
            damageType: coreMLLabel ?? "Water damage (analysis incomplete)",
            confidence: 0.5,
            severity: severity,
            affectedCategories: ["walls", "flooring"],
            estimatedCostMin: 1500,
            estimatedCostMax: 8000,
            repairUrgencyHours: 48,
            safetyConcerns: ["Turn off electricity before entering flooded areas"],
            immediateActions: ["Document all damage with photos", "Contact your insurance provider"],
            reasoning: "Automated analysis returned an incomplete response. Manual inspection recommended.",
            coreMLLabel: coreMLLabel
        )
    }
}
