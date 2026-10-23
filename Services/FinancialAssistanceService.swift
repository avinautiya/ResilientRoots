import Foundation
import SwiftUI

class FinancialAssistanceService: ObservableObject {
    static let shared = FinancialAssistanceService()
    
    @Published var damageEstimates: [DamageEstimate] = []
    @Published var aidPrograms: [AidProgram] = []
    @Published var aidRequests: [AidRequest] = []
    @Published var jobPosts: [JobPost] = []
    @Published var savingsPlans: [SavingsPlan] = []
    @Published var emergencyKits: [EmergencyKit] = []
    @Published var riskProfiles: [RiskProfile] = []
    
    private let openAIService: OpenAIService
    
    init() {
        // Initialize with empty key, will be updated when API key is set
        self.openAIService = OpenAIService()
        loadData()
        setupDefaultAidPrograms()
    }
    
    private func getOpenAIService() -> OpenAIService {
        return OpenAIService()
    }
    
    // MARK: - Damage Estimates
    func createDamageEstimate(
        userId: String,
        zip: String,
        propertyType: PropertyType,
        severity: FloodSeverity,
        categories: [String],
        squareFootage: Double? = nil,
        photoTags: [String] = []
    ) -> DamageEstimate {
        let costEstimates = CostEstimationEngine.shared.estimateDamageCost(
            propertyType: propertyType,
            severity: severity,
            categories: categories,
            squareFootage: squareFootage
        )
        
        let estimate = DamageEstimate(
            userId: userId,
            zip: zip,
            propertyType: propertyType,
            severity: severity,
            categories: costEstimates,
            photoTags: photoTags
        )
        
        damageEstimates.append(estimate)
        saveData()
        return estimate
    }
    
    func generateDamageSummary(for estimate: DamageEstimate, completion: @escaping (String?) -> Void) {
        let prompt = """
        User location: \(estimate.zip), property: \(estimate.propertyType.rawValue), flood severity: \(estimate.severity.rawValue).
        Damage tags: \(estimate.photoTags.joined(separator: ", ")).
        Cost estimate: $\(Int(estimate.totalRange[0])) - $\(Int(estimate.totalRange[1]))
        
        Provide:
        1. Concise recovery cost summary with range.
        2. Top 3 prioritized next steps.
        3. Three inexpensive immediate mitigation tips.
        4. Sample narrative for aid/insurance application.
        """
        
        getOpenAIService().getChatCompletion(prompt: prompt) { response in
            completion(response)
        }
    }
    
    // MARK: - Aid Programs
    private func setupDefaultAidPrograms() {
        if aidPrograms.isEmpty {
            let defaultPrograms = [
                AidProgram(
                    name: "FEMA Individual Assistance",
                    type: .government,
                    eligibility: "Residents in declared disaster areas",
                    requiredDocuments: ["Proof of residence", "Damage photos", "Insurance information"],
                    applicationTemplate: "I am requesting assistance for flood damage at [address]. The damage includes [list damages] and I estimate the cost at [amount].",
                    locationTags: ["750xx", "751xx", "752xx"],
                    maxAmount: 75000
                ),
                AidProgram(
                    name: "Community Flood Relief Fund",
                    type: .community,
                    eligibility: "Local residents affected by flooding",
                    requiredDocuments: ["Photo evidence", "Proof of residence", "Income verification"],
                    applicationTemplate: "I need assistance with [specific need] after the recent flood. I can provide [documents] to support my request.",
                    locationTags: ["750xx"],
                    maxAmount: 5000
                ),
                AidProgram(
                    name: "Emergency Micro-Loan Program",
                    type: .microloan,
                    eligibility: "Residents with flood damage and stable income",
                    requiredDocuments: ["Income verification", "Damage assessment", "Repayment plan"],
                    applicationTemplate: "I am seeking a micro-loan of [amount] to cover [specific expenses]. I can repay this over [timeframe].",
                    locationTags: ["750xx", "751xx"],
                    maxAmount: 10000
                ),
                AidProgram(
                    name: "Red Cross Emergency Assistance",
                    type: .emergency,
                    eligibility: "Anyone affected by disaster",
                    requiredDocuments: ["Photo ID", "Damage description"],
                    applicationTemplate: "I need immediate assistance for [specific needs] due to recent flooding.",
                    locationTags: ["750xx", "751xx", "752xx"]
                )
            ]
            
            aidPrograms = defaultPrograms
            saveData()
        }
    }
    
    func getAidPrograms(for zip: String) -> [AidProgram] {
        return aidPrograms.filter { program in
            program.isActive && (program.locationTags.contains(zip) || program.locationTags.contains("750xx"))
        }
    }
    
    func generateAidApplication(for program: AidProgram, estimate: DamageEstimate, completion: @escaping (String?) -> Void) {
        let prompt = """
        Write a flood relief application narrative for \(program.name).
        Location: \(estimate.zip), flood date: \(estimate.createdAt.formatted(date: .abbreviated, time: .omitted)).
        Damage summary: $\(Int(estimate.totalRange[0])) - $\(Int(estimate.totalRange[1])) for \(estimate.propertyType.rawValue).
        Include urgency, list of damages, and requested support.
        """
        
        getOpenAIService().getChatCompletion(prompt: prompt) { response in
            completion(response)
        }
    }
    
    // MARK: - Aid Requests/Matching
    func createAidRequest(
        userId: String,
        description: String,
        amount: Double,
        role: RequestRole,
        locationZip: String,
        isAnonymous: Bool = false
    ) {
        let request = AidRequest(
            userId: userId,
            description: description,
            amount: amount,
            role: role,
            locationZip: locationZip,
            isAnonymous: isAnonymous
        )
        
        aidRequests.append(request)
        saveData()
    }
    
    func getAidRequests(for zip: String) -> [AidRequest] {
        return aidRequests.filter { $0.locationZip == zip && $0.status == .open }
    }
    
    func generateAidRequestText(amount: Double, purpose: String, zip: String, completion: @escaping (String?) -> Void) {
        let prompt = """
        Generate a 2-3 sentence request for assistance: user needs $\(Int(amount)) for \(purpose) after recent flood in \(zip).
        Include what funds will be used for and one trust-building detail.
        """
        
        getOpenAIService().getChatCompletion(prompt: prompt) { response in
            completion(response)
        }
    }
    
    // MARK: - Job/Gig Posts
    func createJobPost(
        userId: String,
        title: String,
        description: String,
        category: JobCategory,
        locationZip: String,
        compensation: String
    ) {
        let post = JobPost(
            userId: userId,
            title: title,
            description: description,
            category: category,
            locationZip: locationZip,
            compensation: compensation
        )
        
        jobPosts.append(post)
        saveData()
    }
    
    func getJobPosts(for zip: String) -> [JobPost] {
        return jobPosts.filter { $0.locationZip == zip && $0.isActive }
    }
    
    func generateJobListing(service: String, zip: String, completion: @escaping (String?) -> Void) {
        let prompt = """
        Create a short neighborhood post offering \(service) after flooding in \(zip).
        Include scope, fair compensation, and a safety note.
        """
        
        getOpenAIService().getChatCompletion(prompt: prompt) { response in
            completion(response)
        }
    }
    
    // MARK: - Savings & Preparedness
    func createSavingsPlan(userId: String, monthlySavings: Double, targetAmount: Double) -> SavingsPlan {
        let plan = SavingsPlan(userId: userId, monthlySavings: monthlySavings, targetAmount: targetAmount)
        savingsPlans.append(plan)
        saveData()
        return plan
    }
    
    func generateSavingsAdvice(monthlySavings: Double, targetCost: Double, completion: @escaping (String?) -> Void) {
        let prompt = """
        User can save $\(Int(monthlySavings)) per month against a flood recovery cost of $\(Int(targetCost)).
        Give a clear timeline, one automatic habit to build, and a motivational framing.
        """
        
        getOpenAIService().getChatCompletion(prompt: prompt) { response in
            completion(response)
        }
    }
    
    func createEmergencyKit(userId: String) -> EmergencyKit {
        let defaultItems = [
            KitItem(name: "First Aid Kit", cost: 25.0, priority: .high),
            KitItem(name: "Flashlight & Batteries", cost: 15.0, priority: .high),
            KitItem(name: "Emergency Radio", cost: 30.0, priority: .medium),
            KitItem(name: "Water Storage (3 days)", cost: 20.0, priority: .high),
            KitItem(name: "Non-perishable Food", cost: 50.0, priority: .high),
            KitItem(name: "Portable Charger", cost: 25.0, priority: .medium),
            KitItem(name: "Emergency Blankets", cost: 10.0, priority: .medium),
            KitItem(name: "Multi-tool", cost: 20.0, priority: .low),
            KitItem(name: "Duct Tape", cost: 5.0, priority: .low),
            KitItem(name: "Whistle", cost: 3.0, priority: .low)
        ]
        
        let kit = EmergencyKit(userId: userId, items: defaultItems)
        emergencyKits.append(kit)
        saveData()
        return kit
    }
    
    func updateKitItem(kitId: UUID, itemId: UUID, isPurchased: Bool) {
        if let kitIndex = emergencyKits.firstIndex(where: { $0.id == kitId }),
           let itemIndex = emergencyKits[kitIndex].items.firstIndex(where: { $0.id == itemId }) {
            emergencyKits[kitIndex].items[itemIndex].isPurchased = isPurchased
            objectWillChange.send()
            saveData()
        }
    }
    
    // MARK: - Risk Assessment
    func createRiskProfile(userId: String, zip: String, floodFrequency: Int, insurancePremium: Double) -> RiskProfile {
        let profile = RiskProfile(userId: userId, zip: zip, floodFrequency: floodFrequency, insurancePremium: insurancePremium)
        riskProfiles.append(profile)
        saveData()
        return profile
    }
    
    func generateRiskExplanation(frequency: Int, years: Int = 10, completion: @escaping (String?) -> Void) {
        let prompt = """
        Explain: area has had \(frequency) floods in the past \(years) years.
        Describe effects on insurance premiums and list three actions to reduce future financial exposure.
        """
        
        getOpenAIService().getChatCompletion(prompt: prompt) { response in
            completion(response)
        }
    }
    
    // MARK: - Data Persistence
    private func saveData() {
        if let data = try? JSONEncoder().encode(damageEstimates) {
            UserDefaults.standard.set(data, forKey: "damageEstimates")
        }
        if let data = try? JSONEncoder().encode(aidPrograms) {
            UserDefaults.standard.set(data, forKey: "aidPrograms")
        }
        if let data = try? JSONEncoder().encode(aidRequests) {
            UserDefaults.standard.set(data, forKey: "aidRequests")
        }
        if let data = try? JSONEncoder().encode(jobPosts) {
            UserDefaults.standard.set(data, forKey: "jobPosts")
        }
        if let data = try? JSONEncoder().encode(savingsPlans) {
            UserDefaults.standard.set(data, forKey: "savingsPlans")
        }
        if let data = try? JSONEncoder().encode(emergencyKits) {
            UserDefaults.standard.set(data, forKey: "emergencyKits")
        }
        if let data = try? JSONEncoder().encode(riskProfiles) {
            UserDefaults.standard.set(data, forKey: "riskProfiles")
        }
    }
    
    private func loadData() {
        if let data = UserDefaults.standard.data(forKey: "damageEstimates"),
           let estimates = try? JSONDecoder().decode([DamageEstimate].self, from: data) {
            damageEstimates = estimates
        }
        if let data = UserDefaults.standard.data(forKey: "aidPrograms"),
           let programs = try? JSONDecoder().decode([AidProgram].self, from: data) {
            aidPrograms = programs
        }
        if let data = UserDefaults.standard.data(forKey: "aidRequests"),
           let requests = try? JSONDecoder().decode([AidRequest].self, from: data) {
            aidRequests = requests
        }
        if let data = UserDefaults.standard.data(forKey: "jobPosts"),
           let posts = try? JSONDecoder().decode([JobPost].self, from: data) {
            jobPosts = posts
        }
        if let data = UserDefaults.standard.data(forKey: "savingsPlans"),
           let plans = try? JSONDecoder().decode([SavingsPlan].self, from: data) {
            savingsPlans = plans
        }
        if let data = UserDefaults.standard.data(forKey: "emergencyKits"),
           let kits = try? JSONDecoder().decode([EmergencyKit].self, from: data) {
            emergencyKits = kits
        }
        if let data = UserDefaults.standard.data(forKey: "riskProfiles"),
           let profiles = try? JSONDecoder().decode([RiskProfile].self, from: data) {
            riskProfiles = profiles
        }
    }
} 