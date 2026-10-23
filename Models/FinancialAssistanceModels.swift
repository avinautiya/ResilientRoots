import Foundation
import CoreLocation

// MARK: - Damage Estimate Models
struct DamageEstimate: Identifiable, Codable {
    let id: UUID
    let userId: String
    let zip: String
    let propertyType: PropertyType
    let severity: FloodSeverity
    let categories: [String: [Double]] // category: [min, max] cost range
    let totalRange: [Double] // [min, max] total cost
    let photoTags: [String]
    let createdAt: Date
    let gptSummary: String?
    let nextSteps: [String]?
    let mitigationTips: [String]?
    
    init(userId: String, zip: String, propertyType: PropertyType, severity: FloodSeverity, categories: [String: [Double]], photoTags: [String] = []) {
        self.id = UUID()
        self.userId = userId
        self.zip = zip
        self.propertyType = propertyType
        self.severity = severity
        self.categories = categories
        self.photoTags = photoTags
        self.createdAt = Date()
        self.gptSummary = nil
        self.nextSteps = nil
        self.mitigationTips = nil
        
        // Calculate total range
        let totalMin = categories.values.reduce(0) { $0 + $1[0] }
        let totalMax = categories.values.reduce(0) { $0 + $1[1] }
        self.totalRange = [totalMin, totalMax]
    }
}

enum PropertyType: String, CaseIterable, Codable {
    case singleFamily = "Single Family Home"
    case apartment = "Apartment"
    case townhouse = "Townhouse"
    case mobileHome = "Mobile Home"
    case commercial = "Commercial Property"
    
    var baseMultiplier: Double {
        switch self {
        case .singleFamily: return 1.0
        case .apartment: return 0.7
        case .townhouse: return 0.8
        case .mobileHome: return 0.5
        case .commercial: return 1.5
        }
    }
}

enum FloodSeverity: String, CaseIterable, Codable {
    case minor = "Minor"
    case moderate = "Moderate"
    case severe = "Severe"
    case catastrophic = "Catastrophic"
    
    var multiplier: Double {
        switch self {
        case .minor: return 0.5
        case .moderate: return 1.0
        case .severe: return 2.0
        case .catastrophic: return 4.0
        }
    }
}

// MARK: - Aid Program Models
struct AidProgram: Identifiable, Codable {
    let id: UUID
    let name: String
    let type: AidType
    let eligibility: String
    let requiredDocuments: [String]
    let applicationTemplate: String
    let locationTags: [String]
    let maxAmount: Double?
    let lastUpdated: Date
    let isActive: Bool
    
    init(name: String, type: AidType, eligibility: String, requiredDocuments: [String], applicationTemplate: String, locationTags: [String], maxAmount: Double? = nil) {
        self.id = UUID()
        self.name = name
        self.type = type
        self.eligibility = eligibility
        self.requiredDocuments = requiredDocuments
        self.applicationTemplate = applicationTemplate
        self.locationTags = locationTags
        self.maxAmount = maxAmount
        self.lastUpdated = Date()
        self.isActive = true
    }
}

enum AidType: String, CaseIterable, Codable {
    case government = "Government"
    case community = "Community"
    case nonprofit = "Non-Profit"
    case emergency = "Emergency"
    case microloan = "Micro-Loan"
}

// MARK: - Aid Request/Match Models
struct AidRequest: Identifiable, Codable {
    let id: UUID
    let userId: String
    let description: String
    let amount: Double
    let role: RequestRole
    let status: RequestStatus
    let locationZip: String
    let createdAt: Date
    let isAnonymous: Bool
    
    init(userId: String, description: String, amount: Double, role: RequestRole, locationZip: String, isAnonymous: Bool = false) {
        self.id = UUID()
        self.userId = userId
        self.description = description
        self.amount = amount
        self.role = role
        self.status = .open
        self.locationZip = locationZip
        self.createdAt = Date()
        self.isAnonymous = isAnonymous
    }
}

enum RequestRole: String, CaseIterable, Codable {
    case request = "Need Help"
    case offer = "Offer Help"
}

enum RequestStatus: String, CaseIterable, Codable {
    case open = "Open"
    case matched = "Matched"
    case completed = "Completed"
    case cancelled = "Cancelled"
}

// MARK: - Job/Gig Models
struct JobPost: Identifiable, Codable {
    let id: UUID
    let userId: String
    let title: String
    let description: String
    let category: JobCategory
    let locationZip: String
    let compensation: String
    let createdAt: Date
    let isActive: Bool
    let reputation: Int
    
    init(userId: String, title: String, description: String, category: JobCategory, locationZip: String, compensation: String) {
        self.id = UUID()
        self.userId = userId
        self.title = title
        self.description = description
        self.category = category
        self.locationZip = locationZip
        self.compensation = compensation
        self.createdAt = Date()
        self.isActive = true
        self.reputation = 0
    }
}

enum JobCategory: String, CaseIterable, Codable {
    case cleanup = "Cleanup"
    case repair = "Repair"
    case transport = "Transport"
    case childcare = "Childcare"
    case cooking = "Cooking"
    case other = "Other"
}

// MARK: - Savings & Preparedness Models
struct SavingsPlan: Identifiable, Codable {
    let id: UUID
    let userId: String
    let monthlySavings: Double
    let targetAmount: Double
    let monthsToTarget: Int
    let createdAt: Date
    
    init(userId: String, monthlySavings: Double, targetAmount: Double) {
        self.id = UUID()
        self.userId = userId
        self.monthlySavings = monthlySavings
        self.targetAmount = targetAmount
        self.monthsToTarget = Int(ceil(targetAmount / monthlySavings))
        self.createdAt = Date()
    }
}

struct EmergencyKit: Identifiable, Codable {
    let id: UUID
    let userId: String
    var items: [KitItem]
    let totalCost: Double
    let createdAt: Date
    
    init(userId: String, items: [KitItem]) {
        self.id = UUID()
        self.userId = userId
        self.items = items
        self.totalCost = items.reduce(0) { $0 + $1.cost }
        self.createdAt = Date()
    }
}

struct KitItem: Identifiable, Codable {
    let id: UUID
    let name: String
    let cost: Double
    var isPurchased: Bool
    let priority: ItemPriority
    
    init(name: String, cost: Double, priority: ItemPriority = .medium) {
        self.id = UUID()
        self.name = name
        self.cost = cost
        self.isPurchased = false
        self.priority = priority
    }
}

enum ItemPriority: String, CaseIterable, Codable {
    case high = "High"
    case medium = "Medium"
    case low = "Low"
    
    var color: String {
        switch self {
        case .high: return "red"
        case .medium: return "orange"
        case .low: return "green"
        }
    }
}

// MARK: - Risk Profile Model
struct RiskProfile: Identifiable, Codable {
    let id: UUID
    let userId: String
    let zip: String
    let floodFrequency: Int // floods per decade
    let insurancePremium: Double
    let riskLevel: RiskLevel
    let recommendations: [String]
    let resilienceScore: Int // 0-100
    let createdAt: Date
    
    init(userId: String, zip: String, floodFrequency: Int, insurancePremium: Double) {
        self.id = UUID()
        self.userId = userId
        self.zip = zip
        self.floodFrequency = floodFrequency
        self.insurancePremium = insurancePremium
        self.riskLevel = RiskProfile.calculateRiskLevel(frequency: floodFrequency)
        self.recommendations = []
        self.resilienceScore = 0
        self.createdAt = Date()
    }
    
    static func calculateRiskLevel(frequency: Int) -> RiskLevel {
        switch frequency {
        case 0...1: return .low
        case 2...3: return .medium
        case 4...6: return .high
        default: return .veryHigh
        }
    }
}

enum RiskLevel: String, CaseIterable, Codable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case veryHigh = "Very High"
    
    var color: String {
        switch self {
        case .low: return "green"
        case .medium: return "yellow"
        case .high: return "orange"
        case .veryHigh: return "red"
        }
    }
}

// MARK: - Cost Estimation Engine
struct CostEstimationEngine {
    static let shared = CostEstimationEngine()
    
    private let baseCosts: [String: [Double]] = [
        "walls": [2000, 8000],
        "flooring": [1500, 6000],
        "electrical": [800, 3000],
        "plumbing": [1000, 4000],
        "appliances": [500, 3000],
        "furniture": [800, 2500],
        "basement": [3000, 12000],
        "roof": [5000, 20000],
        "landscaping": [500, 2000],
        "mold_remediation": [2000, 8000]
    ]
    
    func estimateDamageCost(
        propertyType: PropertyType,
        severity: FloodSeverity,
        categories: [String],
        squareFootage: Double? = nil
    ) -> [String: [Double]] {
        var estimates: [String: [Double]] = [:]
        
        for category in categories {
            if let baseRange = baseCosts[category] {
                let multiplier = propertyType.baseMultiplier * severity.multiplier
                let adjustedMin = baseRange[0] * multiplier
                let adjustedMax = baseRange[1] * multiplier
                
                // Apply square footage adjustment if available
                let finalMin = squareFootage != nil ? adjustedMin * (squareFootage! / 2000.0) : adjustedMin
                let finalMax = squareFootage != nil ? adjustedMax * (squareFootage! / 2000.0) : adjustedMax
                
                estimates[category] = [finalMin, finalMax]
            }
        }
        
        return estimates
    }
} 