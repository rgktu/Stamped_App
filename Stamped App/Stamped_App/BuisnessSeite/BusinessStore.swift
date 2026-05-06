import SwiftUI
import Foundation
import Combine

// MARK: - Business Profile

struct BusinessProfile: Codable, Equatable {
    var businessName: String = ""
    var category: String = ""
    var address: String = ""
    var legalForm: String = ""
    var vatId: String = ""
    var taxNumber: String = ""
    var accountHolder: String = ""
    var iban: String = ""
    var bic: String = ""
    var description: String = ""
    var coverImageData: Data? = nil
    
    // Geschäft ist nach Registrierung erstmal NICHT online.
    var isPublished: Bool = false
}

// MARK: - Subscription

struct BusinessSubscription: Codable, Equatable {
    var planName: String = "5-Tägige Testphase"
    var isActive: Bool = true
    var nextBillingDate: String = "Nach Ablauf der Testphase"
    var paymentMethodName: String = "Keine Zahlungsmethode"
    var paymentLastDigits: String = ""
}

// MARK: - Stats

struct BusinessStats: Codable, Equatable {
    var stampsToday: Int = 0
    var activeCustomers: Int = 0
    var rewardsRedeemed: Int = 0
    var employeesCount: Int = 0
}

// MARK: - Employee

struct Employee: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var email: String
    var role: String
    
    var initials: String {
        let parts = name.split(separator: " ")
        let letters = parts.prefix(2).compactMap { $0.first }
        return letters.isEmpty ? "MA" : letters.map(String.init).joined().uppercased()
    }
    
    var avatarColor: Color {
        Color(red: 0.45, green: 0.31, blue: 0.22).opacity(0.22)
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case email
        case role
    }
}

// MARK: - Employee Invitation

struct EmployeeInvitation: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var email: String
    var role: String
    var status: String = "Ausstehend"
    var createdAt: Date = Date()
    
    var initials: String {
        let namePart = email.components(separatedBy: "@").first ?? "?"
        let cleaned = namePart
            .replacingOccurrences(of: ".", with: " ")
            .replacingOccurrences(of: "_", with: " ")
        
        let parts = cleaned.split(separator: " ")
        let letters = parts.prefix(2).compactMap { $0.first }
        return letters.isEmpty ? "?" : letters.map(String.init).joined().uppercased()
    }
}

// MARK: - Business Customer

struct BusinessCustomer: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var email: String
    var customerCode: String? = nil
    var stampsCollected: Int
    var rewardsRedeemed: Int
    var lastVisitText: String
    var joinedAt: Date = Date()
    
    var initials: String {
        let parts = name.split(separator: " ")
        let letters = parts.prefix(2).compactMap { $0.first }
        return letters.isEmpty ? "K" : letters.map(String.init).joined().uppercased()
    }
    
    init(
        id: UUID = UUID(),
        name: String,
        email: String,
        customerCode: String? = nil,
        stampsCollected: Int,
        rewardsRedeemed: Int,
        lastVisitText: String,
        joinedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.email = email
        self.customerCode = customerCode
        self.stampsCollected = stampsCollected
        self.rewardsRedeemed = rewardsRedeemed
        self.lastVisitText = lastVisitText
        self.joinedAt = joinedAt
    }
}

// MARK: - Stamp Card

struct StampCard: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var rewardText: String
    var stampsPerPurchase: Int
    var requiredStamps: Int
    var activeUsers: Int
    var rewardsRedeemed: Int
    var isActive: Bool
    var isDraft: Bool
    var stampShape: StampShape
    var cardMaterial: StampCardMaterial
    var createdAt: Date = Date()
    
    var logoImageData: Data? = nil
    var backgroundImageData: Data? = nil
    var stampColorHex: String = "#8B5E3C"
    var roundness: Double = 0.70
    var inkDensity: Double = 0.85
    var selectedVisualMaterialKey: String = "customColor"
    var customMaterialHex: String = "#C8A27A"
    
    var progressPreviewCount: Int {
        max(0, min(requiredStamps, 1))
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case rewardText
        case stampsPerPurchase
        case requiredStamps
        case activeUsers
        case rewardsRedeemed
        case isActive
        case isDraft
        case stampShape
        case cardMaterial
        case createdAt
        case logoImageData
        case backgroundImageData
        case stampColorHex
        case roundness
        case inkDensity
        case selectedVisualMaterialKey
        case customMaterialHex
    }
    
    init(
        id: UUID = UUID(),
        title: String,
        rewardText: String,
        stampsPerPurchase: Int,
        requiredStamps: Int,
        activeUsers: Int,
        rewardsRedeemed: Int,
        isActive: Bool,
        isDraft: Bool,
        stampShape: StampShape,
        cardMaterial: StampCardMaterial,
        createdAt: Date = Date(),
        logoImageData: Data? = nil,
        backgroundImageData: Data? = nil,
        stampColorHex: String = "#8B5E3C",
        roundness: Double = 0.70,
        inkDensity: Double = 0.85,
        selectedVisualMaterialKey: String = "customColor",
        customMaterialHex: String = "#C8A27A"
    ) {
        self.id = id
        self.title = title
        self.rewardText = rewardText
        self.stampsPerPurchase = stampsPerPurchase
        self.requiredStamps = requiredStamps
        self.activeUsers = activeUsers
        self.rewardsRedeemed = rewardsRedeemed
        self.isActive = isActive
        self.isDraft = isDraft
        self.stampShape = stampShape
        self.cardMaterial = cardMaterial
        self.createdAt = createdAt
        self.logoImageData = logoImageData
        self.backgroundImageData = backgroundImageData
        self.stampColorHex = stampColorHex
        self.roundness = roundness
        self.inkDensity = inkDensity
        self.selectedVisualMaterialKey = selectedVisualMaterialKey
        self.customMaterialHex = customMaterialHex
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decode(String.self, forKey: .title)
        rewardText = try container.decode(String.self, forKey: .rewardText)
        stampsPerPurchase = try container.decode(Int.self, forKey: .stampsPerPurchase)
        requiredStamps = try container.decode(Int.self, forKey: .requiredStamps)
        activeUsers = try container.decodeIfPresent(Int.self, forKey: .activeUsers) ?? 0
        rewardsRedeemed = try container.decodeIfPresent(Int.self, forKey: .rewardsRedeemed) ?? 0
        isActive = try container.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
        isDraft = try container.decodeIfPresent(Bool.self, forKey: .isDraft) ?? false
        stampShape = try container.decodeIfPresent(StampShape.self, forKey: .stampShape) ?? .coffee
        cardMaterial = try container.decodeIfPresent(StampCardMaterial.self, forKey: .cardMaterial) ?? .kraft
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        
        logoImageData = try container.decodeIfPresent(Data.self, forKey: .logoImageData)
        backgroundImageData = try container.decodeIfPresent(Data.self, forKey: .backgroundImageData)
        stampColorHex = try container.decodeIfPresent(String.self, forKey: .stampColorHex) ?? "#8B5E3C"
        roundness = try container.decodeIfPresent(Double.self, forKey: .roundness) ?? 0.70
        inkDensity = try container.decodeIfPresent(Double.self, forKey: .inkDensity) ?? 0.85
        selectedVisualMaterialKey = try container.decodeIfPresent(String.self, forKey: .selectedVisualMaterialKey) ?? "customColor"
        customMaterialHex = try container.decodeIfPresent(String.self, forKey: .customMaterialHex) ?? "#C8A27A"
    }
}

enum StampShape: String, Codable, CaseIterable, Identifiable {
    case coffee = "Coffee"
    case star = "Star"
    case heart = "Heart"
    case custom = "Custom"
    
    var id: String { rawValue }
    
    var systemImage: String {
        switch self {
        case .coffee:
            return "cup.and.saucer"
        case .star:
            return "star"
        case .heart:
            return "heart"
        case .custom:
            return "photo"
        }
    }
}

enum StampCardMaterial: String, Codable, CaseIterable, Identifiable {
    case kraft = "Kraftpapier"
    case classicWhite = "Klassisch Weiß"
    case recycling = "Recyclingpapier"
    
    var id: String { rawValue }
}

// MARK: - Business Offers

enum BusinessOfferType: String, Codable, CaseIterable, Identifiable {
    case doubleStamps = "Doppelte Stempel"
    case discount = "Rabatt"
    case freeItem = "Gratis-Artikel"
    case limitedTime = "Zeitlich begrenzt"
    case newProduct = "Neuheit"
    case custom = "Eigene Aktion"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .doubleStamps:
            return "ticket.fill"
        case .discount:
            return "percent"
        case .freeItem:
            return "gift.fill"
        case .limitedTime:
            return "clock.fill"
        case .newProduct:
            return "sparkles"
        case .custom:
            return "megaphone.fill"
        }
    }
}

struct BusinessOffer: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var description: String
    var type: BusinessOfferType
    var validUntil: Date
    var isActive: Bool
    var createdAt: Date = Date()
    
    var isExpired: Bool {
        Calendar.current.startOfDay(for: validUntil) < Calendar.current.startOfDay(for: Date())
    }
    
    var statusText: String {
        if isExpired {
            return "Abgelaufen"
        }
        
        return isActive ? "Aktiv" : "Pausiert"
    }
}

// MARK: - Business Store

final class BusinessStore: ObservableObject {
    
    @Published var profile: BusinessProfile {
        didSet { saveProfile() }
    }
    
    @Published var subscription: BusinessSubscription {
        didSet { saveSubscription() }
    }
    
    @Published var stats: BusinessStats {
        didSet { saveStats() }
    }
    
    @Published var employees: [Employee] {
        didSet {
            saveEmployees()
            syncStats()
        }
    }
    
    @Published var employeeInvitations: [EmployeeInvitation] {
        didSet { saveEmployeeInvitations() }
    }
    
    @Published var customers: [BusinessCustomer] {
        didSet {
            saveCustomers()
            syncStats()
        }
    }
    
    @Published var stampCards: [StampCard] {
        didSet { saveStampCards() }
    }
    
    @Published var offers: [BusinessOffer] {
        didSet { saveOffers() }
    }
    
    private let profileKey = "business_profile"
    private let subscriptionKey = "business_subscription"
    private let statsKey = "business_stats"
    private let employeesKey = "business_employees"
    private let employeeInvitationsKey = "business_employee_invitations"
    private let customersKey = "business_customers"
    private let stampCardsKey = "business_stamp_cards"
    private let offersKey = "business_offers"
    
    init() {
        self.profile = Self.load(BusinessProfile.self, key: profileKey) ?? BusinessProfile()
        self.subscription = Self.load(BusinessSubscription.self, key: subscriptionKey) ?? BusinessSubscription()
        self.stats = Self.load(BusinessStats.self, key: statsKey) ?? BusinessStats()
        self.employees = Self.load([Employee].self, key: employeesKey) ?? []
        self.employeeInvitations = Self.load([EmployeeInvitation].self, key: employeeInvitationsKey) ?? []
        self.customers = Self.load([BusinessCustomer].self, key: customersKey) ?? []
        self.stampCards = Self.load([StampCard].self, key: stampCardsKey) ?? []
        self.offers = Self.load([BusinessOffer].self, key: offersKey) ?? []
        
        ensureCustomerCodes()
        syncStats()
        ensurePublishStateIsValid()
    }
    
    var storeId: String {
        let name = profile.businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        let seed = name.isEmpty ? "STAMPED" : name
        let number = abs(seed.hashValue % 9000) + 1000
        return "#\(number)-W"
    }
    
    var activeStampCard: StampCard? {
        stampCards.first { $0.isActive && !$0.isDraft }
    }
    
    var activeOffers: [BusinessOffer] {
        offers.filter { $0.isActive && !$0.isExpired }
    }
    
    var hasRequiredBusinessProfileData: Bool {
        !profile.businessName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !profile.category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !profile.address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var hasActiveStampCard: Bool {
        activeStampCard != nil
    }
    
    var isBusinessReadyToPublish: Bool {
        hasRequiredBusinessProfileData && hasActiveStampCard
    }
    
    var publishMissingReason: String {
        if !hasRequiredBusinessProfileData {
            return "Bitte hinterlege zuerst Name, Kategorie und Adresse im Geschäftsprofil."
        }
        
        if !hasActiveStampCard {
            return "Erstelle zuerst eine aktive Stempelkarte, bevor du dein Geschäft veröffentlichen kannst."
        }
        
        return ""
    }
    
    func publishBusiness() {
        guard isBusinessReadyToPublish else {
            profile.isPublished = false
            return
        }
        
        profile.isPublished = true
    }
    
    func unpublishBusiness() {
        profile.isPublished = false
    }
    
    func toggleBusinessPublished() {
        if profile.isPublished {
            unpublishBusiness()
        } else {
            publishBusiness()
        }
    }
    
    func ensurePublishStateIsValid() {
        if profile.isPublished && !isBusinessReadyToPublish {
            profile.isPublished = false
        }
    }
    
    // MARK: - Onboarding
    
    func saveFromOnboarding(
        businessName: String,
        category: String,
        address: String,
        legalForm: String,
        vatId: String,
        taxNumber: String,
        accountHolder: String,
        iban: String,
        bic: String,
        selectedPlan: SubscriptionPlan
    ) {
        profile.businessName = businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.category = category.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.legalForm = legalForm.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.vatId = vatId.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.taxNumber = taxNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.accountHolder = accountHolder.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.iban = iban.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.bic = bic.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Wichtig: Nach Registrierung bleibt das Geschäft offline.
        profile.isPublished = false
        
        updateSubscriptionPlan(selectedPlan)
        updatePaymentMethod(
            accountHolder: accountHolder,
            iban: iban,
            bic: bic
        )
    }
    
    // MARK: - Subscription Management
    
    var currentSubscriptionPlan: SubscriptionPlan {
        SubscriptionPlan(rawValue: subscription.planName) ?? .trial
    }
    
    func updateSubscriptionPlan(_ selectedPlan: SubscriptionPlan) {
        subscription.planName = selectedPlan.rawValue
        subscription.isActive = true
        
        if selectedPlan == .trial {
            subscription.nextBillingDate = trialEndDateString()
        } else {
            subscription.nextBillingDate = nextMonthlyBillingDateString()
        }
    }
    
    func updatePaymentMethod(accountHolder: String, iban: String, bic: String) {
        let cleanHolder = accountHolder.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanIban = iban
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .uppercased()
        let cleanBic = bic
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .uppercased()
        
        profile.accountHolder = cleanHolder
        profile.iban = cleanIban
        profile.bic = cleanBic
        
        if cleanIban.isEmpty {
            subscription.paymentMethodName = "Keine Zahlungsmethode"
            subscription.paymentLastDigits = ""
        } else {
            subscription.paymentMethodName = "SEPA-Lastschrift"
            subscription.paymentLastDigits = String(cleanIban.suffix(4))
        }
    }
    
    func refreshNextBillingDateIfNeeded() {
        if currentSubscriptionPlan == .trial {
            if subscription.nextBillingDate.isEmpty || subscription.nextBillingDate == "Nächster Monat" {
                subscription.nextBillingDate = trialEndDateString()
            }
        } else {
            subscription.nextBillingDate = nextMonthlyBillingDateString()
        }
    }
    
    private func nextMonthlyBillingDateString() -> String {
        let calendar = Calendar.current
        let today = Date()
        let nextMonth = calendar.date(byAdding: .month, value: 1, to: today) ?? today
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .long
        
        return formatter.string(from: nextMonth)
    }
    
    private func trialEndDateString() -> String {
        let calendar = Calendar.current
        let today = Date()
        let trialEnd = calendar.date(byAdding: .day, value: 5, to: today) ?? today
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .long
        
        return formatter.string(from: trialEnd)
    }
    
    // MARK: - Employees
    
    func addEmployee(email: String, role: String) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanEmail.isEmpty else { return }
        
        let namePart = cleanEmail.components(separatedBy: "@").first ?? "Mitarbeiter"
        let displayName = namePart
            .replacingOccurrences(of: ".", with: " ")
            .replacingOccurrences(of: "_", with: " ")
            .split(separator: " ")
            .map { $0.prefix(1).uppercased() + $0.dropFirst() }
            .joined(separator: " ")
        
        let employee = Employee(
            name: displayName.isEmpty ? "Neuer Mitarbeiter" : displayName,
            email: cleanEmail,
            role: role
        )
        
        employees.append(employee)
    }
    
    func removeEmployee(_ employee: Employee) {
        employees.removeAll { $0.id == employee.id }
    }
    
    func createEmployeeInvitation(email: String, role: String) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanEmail.isEmpty else { return }
        
        let invitation = EmployeeInvitation(
            email: cleanEmail,
            role: role,
            status: "Ausstehend",
            createdAt: Date()
        )
        
        employeeInvitations.append(invitation)
    }
    
    func removeEmployeeInvitation(_ invitation: EmployeeInvitation) {
        employeeInvitations.removeAll { $0.id == invitation.id }
    }
    
    func acceptInvitation(_ invitation: EmployeeInvitation) {
        addEmployee(email: invitation.email, role: invitation.role)
        removeEmployeeInvitation(invitation)
    }
    
    // MARK: - Customers
    
    func addCustomer(
        name: String,
        email: String,
        customerCode: String? = nil,
        stampsCollected: Int = 0,
        rewardsRedeemed: Int = 0,
        lastVisitText: String = "Gerade eben"
    ) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        
        let finalCode = normalizedCustomerCode(customerCode ?? "") ?? generateUniqueCustomerCode()
        
        let customer = BusinessCustomer(
            name: cleanName,
            email: cleanEmail,
            customerCode: finalCode,
            stampsCollected: stampsCollected,
            rewardsRedeemed: rewardsRedeemed,
            lastVisitText: lastVisitText
        )
        
        customers.append(customer)
    }
    
    func removeCustomer(_ customer: BusinessCustomer) {
        customers.removeAll { $0.id == customer.id }
    }
    
    func customer(with id: UUID) -> BusinessCustomer? {
        customers.first { $0.id == id }
    }
    
    func findCustomer(byCode rawCode: String) -> BusinessCustomer? {
        guard let code = normalizedCustomerCode(rawCode) else {
            return nil
        }
        
        return customers.first { customer in
            normalizedCustomerCode(customer.customerCode ?? "") == code
        }
    }
    
    func normalizedCustomerCode(_ rawValue: String) -> String? {
        let uppercased = rawValue
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        
        let digitsOnly = uppercased.filter { $0.isNumber }
        
        guard digitsOnly.count >= 6 else {
            return nil
        }
        
        if digitsOnly.count >= 8 {
            return String(digitsOnly.prefix(8))
        }
        
        return String(digitsOnly)
    }
    
    func customerProgressStamps(_ customer: BusinessCustomer) -> Int {
        guard let activeStampCard else {
            return 0
        }
        
        let required = activeStampCard.requiredStamps
        
        guard required > 0 else {
            return 0
        }
        
        let rest = customer.stampsCollected % required
        
        if customer.stampsCollected > 0 && rest == 0 && availableRewards(for: customer.id) > 0 {
            return required
        }
        
        return rest
    }
    
    func availableRewards(for customerId: UUID) -> Int {
        guard let activeStampCard else {
            return 0
        }
        
        guard let customer = customer(with: customerId) else {
            return 0
        }
        
        let required = activeStampCard.requiredStamps
        
        guard required > 0 else {
            return 0
        }
        
        let earnedRewards = customer.stampsCollected / required
        return max(earnedRewards - customer.rewardsRedeemed, 0)
    }
    
    @discardableResult
    func addStampToCustomer(customerId: UUID) -> Bool {
        guard let activeStampCard else {
            return false
        }
        
        guard let index = customers.firstIndex(where: { $0.id == customerId }) else {
            return false
        }
        
        let stampsToAdd = max(1, activeStampCard.stampsPerPurchase)
        
        customers[index].stampsCollected += stampsToAdd
        customers[index].lastVisitText = "Gerade eben"
        
        stats.stampsToday += stampsToAdd
        
        if let cardIndex = stampCards.firstIndex(where: { $0.id == activeStampCard.id }) {
            stampCards[cardIndex].activeUsers = customers.filter { $0.stampsCollected > 0 }.count
        }
        
        syncStats()
        return true
    }
    
    @discardableResult
    func redeemRewardForCustomer(customerId: UUID) -> Bool {
        guard let activeStampCard else {
            return false
        }
        
        guard availableRewards(for: customerId) > 0 else {
            return false
        }
        
        guard let customerIndex = customers.firstIndex(where: { $0.id == customerId }) else {
            return false
        }
        
        customers[customerIndex].rewardsRedeemed += 1
        customers[customerIndex].lastVisitText = "Gerade eben"
        
        if let cardIndex = stampCards.firstIndex(where: { $0.id == activeStampCard.id }) {
            stampCards[cardIndex].rewardsRedeemed += 1
        }
        
        syncStats()
        return true
    }
    
    private func ensureCustomerCodes() {
        var didChange = false
        
        for index in customers.indices {
            if normalizedCustomerCode(customers[index].customerCode ?? "") == nil {
                customers[index].customerCode = generateUniqueCustomerCode()
                didChange = true
            }
        }
        
        if didChange {
            saveCustomers()
        }
    }
    
    private func generateUniqueCustomerCode() -> String {
        var code = ""
        
        repeat {
            code = String(Int.random(in: 10_000_000...99_999_999))
        } while customers.contains(where: { normalizedCustomerCode($0.customerCode ?? "") == code })
        
        return code
    }
    
    // MARK: - Stamp Cards
    
    func addStampCard(
        title: String,
        rewardText: String,
        stampsPerPurchase: Int,
        requiredStamps: Int,
        stampShape: StampShape,
        cardMaterial: StampCardMaterial,
        logoImageData: Data? = nil,
        backgroundImageData: Data? = nil,
        stampColorHex: String = "#8B5E3C",
        roundness: Double = 0.70,
        inkDensity: Double = 0.85,
        selectedVisualMaterialKey: String = "customColor",
        customMaterialHex: String = "#C8A27A",
        isDraft: Bool = false
    ) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanReward = rewardText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanTitle.isEmpty else { return }
        guard !cleanReward.isEmpty else { return }
        
        let card = StampCard(
            title: cleanTitle,
            rewardText: cleanReward,
            stampsPerPurchase: max(1, stampsPerPurchase),
            requiredStamps: max(1, requiredStamps),
            activeUsers: 0,
            rewardsRedeemed: 0,
            isActive: !isDraft,
            isDraft: isDraft,
            stampShape: stampShape,
            cardMaterial: cardMaterial,
            logoImageData: logoImageData,
            backgroundImageData: backgroundImageData,
            stampColorHex: stampColorHex,
            roundness: roundness,
            inkDensity: inkDensity,
            selectedVisualMaterialKey: selectedVisualMaterialKey,
            customMaterialHex: customMaterialHex
        )
        
        stampCards.append(card)
        ensurePublishStateIsValid()
    }
    
    func updateStampCard(_ updatedCard: StampCard) {
        guard let index = stampCards.firstIndex(where: { $0.id == updatedCard.id }) else { return }
        
        stampCards[index] = updatedCard
        ensurePublishStateIsValid()
    }
    
    func removeStampCard(_ card: StampCard) {
        stampCards.removeAll { $0.id == card.id }
        ensurePublishStateIsValid()
    }
    
    func activateStampCard(_ card: StampCard) {
        guard let index = stampCards.firstIndex(where: { $0.id == card.id }) else { return }
        
        stampCards[index].isActive = true
        stampCards[index].isDraft = false
        
        ensurePublishStateIsValid()
    }
    
    // MARK: - Offers
    
    func addOffer(
        title: String,
        description: String,
        type: BusinessOfferType,
        validUntil: Date,
        isActive: Bool = true
    ) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanTitle.isEmpty else { return }
        guard !cleanDescription.isEmpty else { return }
        
        let offer = BusinessOffer(
            title: cleanTitle,
            description: cleanDescription,
            type: type,
            validUntil: validUntil,
            isActive: isActive,
            createdAt: Date()
        )
        
        offers.append(offer)
    }
    
    func updateOffer(_ updatedOffer: BusinessOffer) {
        guard let index = offers.firstIndex(where: { $0.id == updatedOffer.id }) else { return }
        offers[index] = updatedOffer
    }
    
    func removeOffer(_ offer: BusinessOffer) {
        offers.removeAll { $0.id == offer.id }
    }
    
    func toggleOfferActive(_ offer: BusinessOffer) {
        guard let index = offers.firstIndex(where: { $0.id == offer.id }) else { return }
        offers[index].isActive.toggle()
    }
    
    // MARK: - Stats
    
    func syncStats() {
        stats.employeesCount = employees.count
        stats.activeCustomers = customers.count
        stats.rewardsRedeemed = customers.reduce(0) { $0 + $1.rewardsRedeemed }
    }
    
    func resetAllBusinessData() {
        UserDefaults.standard.removeObject(forKey: profileKey)
        UserDefaults.standard.removeObject(forKey: subscriptionKey)
        UserDefaults.standard.removeObject(forKey: statsKey)
        UserDefaults.standard.removeObject(forKey: employeesKey)
        UserDefaults.standard.removeObject(forKey: employeeInvitationsKey)
        UserDefaults.standard.removeObject(forKey: customersKey)
        UserDefaults.standard.removeObject(forKey: stampCardsKey)
        UserDefaults.standard.removeObject(forKey: offersKey)
        
        profile = BusinessProfile()
        subscription = BusinessSubscription()
        stats = BusinessStats()
        employees = []
        employeeInvitations = []
        customers = []
        stampCards = []
        offers = []
        
        syncStats()
    }
    
    // MARK: - Save Helpers
    
    private func saveProfile() {
        Self.save(profile, key: profileKey)
    }
    
    private func saveSubscription() {
        Self.save(subscription, key: subscriptionKey)
    }
    
    private func saveStats() {
        Self.save(stats, key: statsKey)
    }
    
    private func saveEmployees() {
        Self.save(employees, key: employeesKey)
    }
    
    private func saveEmployeeInvitations() {
        Self.save(employeeInvitations, key: employeeInvitationsKey)
    }
    
    private func saveCustomers() {
        Self.save(customers, key: customersKey)
    }
    
    private func saveStampCards() {
        Self.save(stampCards, key: stampCardsKey)
    }
    
    private func saveOffers() {
        Self.save(offers, key: offersKey)
    }
    
    private static func save<T: Codable>(_ value: T, key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
    
    private static func load<T: Codable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
