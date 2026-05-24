import SwiftUI
import Foundation
import Combine
import FirebaseFirestore

// MARK: - Verification

enum BusinessVerificationStatus: String, Codable, Equatable {
    case pending
    case approved
    case rejected
    case suspended
}

enum BusinessSubscriptionStatus: String, Codable, Equatable {
    case pendingVerification
    case active
    case inactive
    case cancelled
    case paymentRequired
    case paymentPending
}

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
    var coverImageURL: String? = nil
    
    var isPublished: Bool = false
    
    var verificationStatus: BusinessVerificationStatus = .approved
    var verificationSubmittedAt: Date? = nil
    var verifiedAt: Date? = Date()
    var verificationMessage: String = "Dein Geschäft ist im Demo-Modus freigeschaltet."
}

// MARK: - Subscription

struct BusinessSubscription: Codable, Equatable {
    var planName: String = "30-Tägige Testphase"
    var isActive: Bool = true
    var status: BusinessSubscriptionStatus = .active
    var nextBillingDate: String = "Nach Ablauf der Testphase"
    var paymentMethodName: String = "Demo-Zahlungsmethode"
    var paymentLastDigits: String = "0000"
    var isPaymentMethodVerified: Bool = true
    
    var trialStartedAt: Date? = Date()
    var trialEndsAt: Date? = Calendar.current.date(byAdding: .day, value: 30, to: Date())
    var hasUsedTrial: Bool = true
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
    var userId: String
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
    
    init(
        id: UUID = UUID(),
        userId: String = "",
        name: String,
        email: String,
        role: String
    ) {
        self.id = id
        self.userId = userId
        self.name = name
        self.email = email
        self.role = role
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId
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
    
    var logoImageURL: String? = nil
    var backgroundImageURL: String? = nil
    var logoImageStoragePath: String? = nil
    var backgroundImageStoragePath: String? = nil
    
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
        case logoImageURL
        case backgroundImageURL
        case logoImageStoragePath
        case backgroundImageStoragePath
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
        logoImageURL: String? = nil,
        backgroundImageURL: String? = nil,
        logoImageStoragePath: String? = nil,
        backgroundImageStoragePath: String? = nil,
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
        self.logoImageURL = logoImageURL
        self.backgroundImageURL = backgroundImageURL
        self.logoImageStoragePath = logoImageStoragePath
        self.backgroundImageStoragePath = backgroundImageStoragePath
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
        logoImageURL = try container.decodeIfPresent(String.self, forKey: .logoImageURL)
        backgroundImageURL = try container.decodeIfPresent(String.self, forKey: .backgroundImageURL)
        logoImageStoragePath = try container.decodeIfPresent(String.self, forKey: .logoImageStoragePath)
        backgroundImageStoragePath = try container.decodeIfPresent(String.self, forKey: .backgroundImageStoragePath)
        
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

    var firestoreId: String? = nil

    var id: UUID = UUID()

    var businessId: String = ""

    var title: String

    var description: String

    var type: BusinessOfferType

    var validUntil: Date

    var isActive: Bool

    var createdAt: Date = Date()

    var isExpired: Bool {
        Calendar.current.startOfDay(for: validUntil)
        <
        Calendar.current.startOfDay(for: Date())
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
    
    private let liveSyncService = BusinessLiveSyncService()
    private let contentService = BusinessContentService()
    
    private var stampCardsListener: ListenerRegistration?
    private var customersListener: ListenerRegistration?
    private var activeBusinessIdForContentSync: String?
    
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
        refreshNextBillingDateIfNeeded()
    }
    
    // MARK: - Backend Ready Access State
    
    var isBusinessVerified: Bool {
        profile.verificationStatus == .approved
    }
    
    var hasSubmittedPaymentData: Bool {
        let holder = profile.accountHolder.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanIban = profile.iban
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .uppercased()
        
        return !holder.isEmpty && cleanIban.count >= 15 && !subscription.paymentLastDigits.isEmpty
    }
    
    var hasValidPaymentMethod: Bool {
        subscription.isPaymentMethodVerified && hasSubmittedPaymentData
    }
    
    var isTrialPlan: Bool {
        currentSubscriptionPlan == .trial
    }
    
    var isTrialExpired: Bool {
        guard currentSubscriptionPlan == .trial else {
            return false
        }
        
        guard let trialEndsAt = subscription.trialEndsAt else {
            return false
        }
        
        return Date() >= trialEndsAt
    }
    
    var trialDaysRemaining: Int {
        guard let trialEndsAt = subscription.trialEndsAt else {
            return 0
        }
        
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let end = calendar.startOfDay(for: trialEndsAt)
        let days = calendar.dateComponents([.day], from: today, to: end).day ?? 0
        
        return max(days, 0)
    }
    
    var trialStateText: String {
        if isTrialExpired {
            return "Testphase abgelaufen"
        }
        
        if currentSubscriptionPlan == .trial {
            if trialDaysRemaining == 1 {
                return "Noch 1 Tag Testphase"
            }
            
            return "Noch \(trialDaysRemaining) Tage Testphase"
        }
        
        return "Kein Testplan aktiv"
    }
    
    var canUseBusinessFeatures: Bool {
        isBusinessVerified &&
        subscription.isActive &&
        subscription.status == .active &&
        !isTrialExpired
    }
    
    var isPaymentMissing: Bool {
        isBusinessVerified && !hasSubmittedPaymentData
    }
    
    var isPaymentPending: Bool {
        isBusinessVerified && hasSubmittedPaymentData && !subscription.isPaymentMethodVerified
    }
    
    var verificationStatusTitle: String {
        if isTrialExpired {
            return "Testphase abgelaufen"
        }
        
        if isPaymentMissing {
            return "Zahlungsmethode erforderlich"
        }
        
        if isPaymentPending {
            return "Zahlungsmethode wird geprüft"
        }
        
        switch profile.verificationStatus {
        case .pending:
            return "Verifizierung läuft"
        case .approved:
            return "Geschäft verifiziert"
        case .rejected:
            return "Verifizierung abgelehnt"
        case .suspended:
            return "Geschäft gesperrt"
        }
    }
    
    var verificationStatusText: String {
        if isTrialExpired {
            return "Deine Testphase ist abgelaufen. Wähle Pro oder Premium, um die Geschäftsfunktionen wieder zu aktivieren."
        }
        
        if isPaymentMissing {
            return "Dein Geschäft ist verifiziert, aber es ist keine gültige Zahlungsmethode hinterlegt."
        }
        
        if isPaymentPending {
            return "Deine Zahlungsmethode wurde eingereicht und wird geprüft."
        }
        
        switch profile.verificationStatus {
        case .pending:
            return "Dein Geschäft wurde eingereicht und wird geprüft."
        case .approved:
            return "Dein Geschäft wurde verifiziert. Du kannst die Geschäftsfunktionen nutzen."
        case .rejected:
            return "Deine Verifizierung wurde abgelehnt. Bitte prüfe deine Angaben."
        case .suspended:
            return "Dein Geschäft wurde gesperrt. Bitte kontaktiere den Support."
        }
    }
    
    var subscriptionStatusText: String {
        if isTrialExpired {
            return "Testphase abgelaufen"
        }
        
        switch subscription.status {
        case .pendingVerification:
            return "Wartet auf Verifizierung"
        case .active:
            return "Aktiv"
        case .inactive:
            return "Inaktiv"
        case .cancelled:
            return "Gekündigt"
        case .paymentRequired:
            return "Zahlung erforderlich"
        case .paymentPending:
            return "Zahlung in Prüfung"
        }
    }
    
    var shouldBeVisibleToCustomers: Bool {
        profile.isPublished && canPublishFromApp
    }
    
    // MARK: - General
    
    var storeId: String {
        let name = profile.businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        let seed = name.isEmpty ? "STAMPED" : name
        let number = abs(seed.hashValue % 9000) + 1000
        return "#\(number)-W"
    }
    
    var activeStampCard: StampCard? {
        stampCards
            .filter { $0.isActive && !$0.isDraft }
            .sorted { $0.createdAt < $1.createdAt }
            .first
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
        canPublishFromApp
    }
    
    var publishMissingReason: String {
        if !isBusinessVerified {
            return "Dein Geschäft muss zuerst von Stamped freigeschaltet werden."
        }
        
        if subscription.status != .active || !subscription.isActive {
            return "Dein Abo ist aktuell nicht aktiv."
        }
        
        if isTrialExpired {
            return "Deine Testphase ist abgelaufen. Wähle Pro oder Premium, um dein Geschäft wieder zu veröffentlichen."
        }
        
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
        if !canUseBusinessFeatures {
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
        subscription.status = .active
        
        if selectedPlan == .trial {
            if subscription.trialStartedAt == nil {
                subscription.trialStartedAt = Date()
            }
            
            if subscription.trialEndsAt == nil {
                subscription.trialEndsAt = Calendar.current.date(byAdding: .day, value: 30, to: Date())
            }
            
            subscription.hasUsedTrial = true
            subscription.nextBillingDate = formattedDate(subscription.trialEndsAt ?? Date())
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
        
        if cleanHolder.isEmpty || cleanIban.isEmpty {
            subscription.paymentMethodName = "Keine Zahlungsmethode"
            subscription.paymentLastDigits = ""
            subscription.isPaymentMethodVerified = false
        } else {
            subscription.paymentMethodName = "SEPA-Lastschrift"
            subscription.paymentLastDigits = String(cleanIban.suffix(4))
            subscription.isPaymentMethodVerified = true
        }
        
        subscription.isActive = true
        subscription.status = .active
    }
    
    func removePaymentMethod() {
        profile.accountHolder = ""
        profile.iban = ""
        profile.bic = ""
        
        subscription.paymentMethodName = "Keine Zahlungsmethode"
        subscription.paymentLastDigits = ""
        subscription.isPaymentMethodVerified = false
        subscription.status = .paymentRequired
        subscription.isActive = false
        
        profile.isPublished = false
    }
    
    func approvePaymentMethodForDemo() {
        subscription.isPaymentMethodVerified = true
        subscription.status = .active
        subscription.isActive = true
        
        if subscription.paymentLastDigits.isEmpty {
            subscription.paymentMethodName = "Demo-Zahlungsmethode"
            subscription.paymentLastDigits = "0000"
        }
    }
    
    func refreshNextBillingDateIfNeeded() {
        if currentSubscriptionPlan == .trial {
            if subscription.trialEndsAt == nil {
                subscription.trialEndsAt = Calendar.current.date(byAdding: .day, value: 30, to: Date())
            }
            
            subscription.nextBillingDate = formattedDate(subscription.trialEndsAt ?? Date())
        } else {
            subscription.nextBillingDate = nextMonthlyBillingDateString()
        }
    }
    
    private func nextMonthlyBillingDateString() -> String {
        let calendar = Calendar.current
        let today = Date()
        let nextMonth = calendar.date(byAdding: .month, value: 1, to: today) ?? today
        return formattedDate(nextMonth)
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .long
        return formatter.string(from: date)
    }
    
    // MARK: - Employees
    
    func addEmployee(email: String, role: String) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanEmail.isEmpty else { return }
        
        guard !employees.contains(where: { $0.email.lowercased() == cleanEmail.lowercased() }) else {
            return
        }
        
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
        
        guard !employeeInvitations.contains(where: { $0.email.lowercased() == cleanEmail.lowercased() }) else {
            return
        }
        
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
    
    func addDemoEmployees() {
        addEmployee(email: "lena.mueller@demo.de", role: "Manager")
        addEmployee(email: "tom.becker@demo.de", role: "Staff")
        createEmployeeInvitation(email: "sarah.wagner@demo.de", role: "Staff")
        syncStats()
    }
    
    // MARK: - Firestore Content Sync
    
    func startBusinessContentLiveSync(
        businessId: String?,
        onError: ((String) -> Void)? = nil
    ) {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        activeBusinessIdForContentSync = cleanBusinessId
        
        guard !cleanBusinessId.isEmpty else {
            onError?("Keine Business-ID für Inhalte gefunden.")
            return
        }
        
        stampCardsListener?.remove()
        customersListener?.remove()
        
        stampCardsListener = contentService.listenToStampCards(
            businessId: cleanBusinessId,
            onUpdate: { [weak self] cards in
                DispatchQueue.main.async {
                    self?.stampCards = cards
                    self?.syncStats()
                }
            },
            onError: { errorMessage in
                DispatchQueue.main.async {
                    onError?(errorMessage)
                }
            }
        )
        
        customersListener = contentService.listenToCustomers(
            businessId: cleanBusinessId,
            onUpdate: { [weak self] customers in
                DispatchQueue.main.async {
                    self?.customers = customers
                    self?.syncStats()
                }
            },
            onError: { errorMessage in
                DispatchQueue.main.async {
                    onError?(errorMessage)
                }
            }
        )
    }
    
    func stopBusinessContentLiveSync() {
        stampCardsListener?.remove()
        customersListener?.remove()
        stampCardsListener = nil
        customersListener = nil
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
        
        if !cleanEmail.isEmpty {
            guard !customers.contains(where: { $0.email.lowercased() == cleanEmail.lowercased() }) else {
                return
            }
        }
        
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
        syncStats()
        
        contentService.saveCustomer(
            businessId: activeBusinessIdForContentSync,
            customer: customer
        )
    }
    
    func addDemoCustomers() {
        let demoCustomers: [(String, String, String, Int, Int, String)] = [
            ("Max Mustermann", "max.mustermann@example.com", "928374", 6, 0, "Gerade eben"),
            ("Anna Keller", "anna.keller@example.com", "18472936", 3, 0, "Heute"),
            ("Max Schneider", "max.schneider@example.com", "58392014", 12, 1, "Gestern"),
            ("Lea Hoffmann", "lea.hoffmann@example.com", "72910485", 8, 0, "Vor 2 Tagen"),
            ("Jonas Weber", "jonas.weber@example.com", "64028193", 21, 2, "Vor 3 Tagen"),
            ("Mia Fischer", "mia.fischer@example.com", "91827364", 15, 1, "Letzte Woche"),
            ("Noah Braun", "noah.braun@example.com", "30291847", 1, 0, "Gerade eben")
        ]
        
        for demo in demoCustomers {
            addCustomer(
                name: demo.0,
                email: demo.1,
                customerCode: demo.2,
                stampsCollected: demo.3,
                rewardsRedeemed: demo.4,
                lastVisitText: demo.5
            )
        }
        
        syncStats()
    }
    
    func ensureDemoScanCustomerExists() {
        if findCustomer(byCode: "928374") == nil {
            addCustomer(
                name: "Max Mustermann",
                email: "max.mustermann@example.com",
                customerCode: "928374",
                stampsCollected: 6,
                rewardsRedeemed: 0,
                lastVisitText: "Gerade eben"
            )
        }
        
        syncStats()
    }
    
    func ensureDemoCustomerOnly() {
        ensureDemoScanCustomerExists()
    }
    
    func removeCustomer(_ customer: BusinessCustomer) {
        customers.removeAll { $0.id == customer.id }
        syncStats()
        
        contentService.deleteCustomer(
            businessId: activeBusinessIdForContentSync,
            customer: customer
        )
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
    
    func findCustomerForScan(code: String) -> BusinessCustomer? {
        let cleanCode = normalizedCustomerCode(code) ?? code.filter { $0.isNumber }
        
        guard !cleanCode.isEmpty else {
            return nil
        }
        
        if let matchedCustomer = findCustomer(byCode: cleanCode) {
            return matchedCustomer
        }
        
        return customers.first { customer in
            normalizedCustomerCode(customer.customerCode ?? "") == cleanCode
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
    
    func addStampToCustomerRemote(
        customerId: UUID,
        completion: @escaping (Bool, String?) -> Void
    ) {
        guard let activeStampCard else {
            completion(false, "Keine aktive Stempelkarte gefunden.")
            return
        }
        
        contentService.addStampTransaction(
            businessId: activeBusinessIdForContentSync,
            customerId: customerId,
            activeCard: activeStampCard
        ) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    completion(true, nil)
                case .failure(let error):
                    completion(false, error.localizedDescription)
                }
            }
        }
    }
    
    func redeemRewardForCustomerRemote(
        customerId: UUID,
        completion: @escaping (Bool, String?) -> Void
    ) {
        guard let activeStampCard else {
            completion(false, "Keine aktive Stempelkarte gefunden.")
            return
        }
        
        contentService.redeemRewardTransaction(
            businessId: activeBusinessIdForContentSync,
            customerId: customerId,
            activeCard: activeStampCard
        ) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    completion(true, nil)
                case .failure(let error):
                    completion(false, error.localizedDescription)
                }
            }
        }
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

    var managedStampCard: StampCard? {
        stampCards
            .filter { !$0.isDraft }
            .sorted { $0.createdAt < $1.createdAt }
            .first
        ??
        stampCards
            .sorted { $0.createdAt < $1.createdAt }
            .first
    }

    var hasAnyStampCard: Bool {
        managedStampCard != nil
    }

    func addStampCard(
        title: String,
        rewardText: String,
        stampsPerPurchase: Int,
        requiredStamps: Int,
        stampShape: StampShape,
        cardMaterial: StampCardMaterial,
        logoImageData: Data? = nil,
        backgroundImageData: Data? = nil,
        logoImageURL: String? = nil,
        backgroundImageURL: String? = nil,
        logoImageStoragePath: String? = nil,
        backgroundImageStoragePath: String? = nil,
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
        
        let existingCard = managedStampCard
        
        let card = StampCard(
            id: existingCard?.id ?? UUID(),
            title: cleanTitle,
            rewardText: cleanReward,
            stampsPerPurchase: max(1, stampsPerPurchase),
            requiredStamps: max(1, requiredStamps),
            activeUsers: existingCard?.activeUsers ?? 0,
            rewardsRedeemed: existingCard?.rewardsRedeemed ?? 0,
            isActive: true,
            isDraft: false,
            stampShape: stampShape,
            cardMaterial: cardMaterial,
            createdAt: existingCard?.createdAt ?? Date(),
            logoImageData: logoImageData,
            backgroundImageData: backgroundImageData,
            logoImageURL: logoImageURL,
            backgroundImageURL: backgroundImageURL,
            logoImageStoragePath: logoImageStoragePath,
            backgroundImageStoragePath: backgroundImageStoragePath,
            stampColorHex: stampColorHex,
            roundness: roundness,
            inkDensity: inkDensity,
            selectedVisualMaterialKey: selectedVisualMaterialKey,
            customMaterialHex: customMaterialHex
        )
        
        stampCards = [card]
        ensurePublishStateIsValid()
        
        contentService.saveSingleStampCard(
            businessId: activeBusinessIdForContentSync,
            card: card
        ) { [weak self] result in
            guard case .success = result else { return }
            
            self?.contentService.rebuildActiveUsersForStampCard(
                businessId: self?.activeBusinessIdForContentSync,
                activeCard: card
            )
        }
    }
    
    func updateStampCard(_ updatedCard: StampCard) {
        var finalCard = updatedCard
        finalCard.isActive = true
        finalCard.isDraft = false
        
        stampCards = [finalCard]
        ensurePublishStateIsValid()
        
        contentService.saveSingleStampCard(
            businessId: activeBusinessIdForContentSync,
            card: finalCard
        ) { [weak self] result in
            guard case .success = result else { return }
            
            self?.contentService.rebuildActiveUsersForStampCard(
                businessId: self?.activeBusinessIdForContentSync,
                activeCard: finalCard
            )
        }
    }

    func removeStampCard(_ card: StampCard) {
        stampCards.removeAll { $0.id == card.id }
        
        if stampCards.filter({ $0.isActive && !$0.isDraft }).isEmpty {
            profile.isPublished = false
        }
        
        syncStats()
        
        contentService.deleteStampCard(
            businessId: activeBusinessIdForContentSync,
            card: card
        )
    }

    func activateStampCard(_ card: StampCard) {
        var updatedCard = card
        updatedCard.isActive = true
        updatedCard.isDraft = false
        
        stampCards = [updatedCard]
        ensurePublishStateIsValid()
        
        contentService.saveSingleStampCard(
            businessId: activeBusinessIdForContentSync,
            card: updatedCard
        ) { [weak self] result in
            guard case .success = result else { return }
            
            self?.contentService.rebuildActiveUsersForStampCard(
                businessId: self?.activeBusinessIdForContentSync,
                activeCard: updatedCard
            )
        }
    }
    
    // MARK: - Offers

    private let offersService = OffersService()

    private var cleanActiveBusinessId: String {
        activeBusinessIdForContentSync?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    func loadOffersFromFirestore(businessId: String? = nil) {
        let finalBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? cleanActiveBusinessId
        
        guard !finalBusinessId.isEmpty else {
            print("❌ Angebote konnten nicht geladen werden: Keine Business-ID gefunden.")
            return
        }

        Task {
            do {
                let loadedOffers = try await offersService.loadOffers(
                    for: finalBusinessId
                )

                await MainActor.run {
                    self.offers = loadedOffers
                }

            } catch {
                print("❌ Fehler beim Laden der Angebote:", error)
            }
        }
    }

    func addOffer(
        title: String,
        description: String,
        type: BusinessOfferType,
        validUntil: Date,
        isActive: Bool = true
    ) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalBusinessId = cleanActiveBusinessId

        guard !cleanTitle.isEmpty else { return }
        guard !cleanDescription.isEmpty else { return }
        guard !finalBusinessId.isEmpty else {
            print("❌ Angebot konnte nicht erstellt werden: Keine Business-ID gefunden.")
            return
        }

        let offer = BusinessOffer(
            firestoreId: nil,
            id: UUID(),
            businessId: finalBusinessId,
            title: cleanTitle,
            description: cleanDescription,
            type: type,
            validUntil: validUntil,
            isActive: isActive,
            createdAt: Date()
        )

        offers.append(offer)

        Task {
            do {
                try await offersService.createOffer(offer)
                await MainActor.run {
                    self.loadOffersFromFirestore(businessId: finalBusinessId)
                }
            } catch {
                print("❌ Fehler beim Speichern:", error)
            }
        }
    }

    func updateOffer(_ updatedOffer: BusinessOffer) {
        guard let index = offers.firstIndex(where: { $0.id == updatedOffer.id }) else {
            return
        }

        offers[index] = updatedOffer

        Task {
            do {
                try await offersService.updateOffer(updatedOffer)
                await MainActor.run {
                    self.loadOffersFromFirestore(businessId: updatedOffer.businessId)
                }
            } catch {
                print("❌ Fehler beim Aktualisieren:", error)
            }
        }
    }

    func removeOffer(_ offer: BusinessOffer) {
        offers.removeAll { $0.id == offer.id }

        Task {
            do {
                try await offersService.deleteOffer(offer)
                await MainActor.run {
                    self.loadOffersFromFirestore(businessId: offer.businessId)
                }
            } catch {
                print("❌ Fehler beim Löschen:", error)
            }
        }
    }

    func toggleOfferActive(_ offer: BusinessOffer) {
        guard let index = offers.firstIndex(where: { $0.id == offer.id }) else {
            return
        }

        offers[index].isActive.toggle()
        let updatedOffer = offers[index]

        Task {
            do {
                try await offersService.updateOffer(updatedOffer)
                await MainActor.run {
                    self.loadOffersFromFirestore(businessId: updatedOffer.businessId)
                }
            } catch {
                print("❌ Fehler beim Aktivieren:", error)
            }
        }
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
    
    // MARK: - Live Firestore Sync
    
    func startBusinessLiveSync(
        businessId: String?,
        onError: ((String) -> Void)? = nil
    ) {
        liveSyncService.startListening(
            businessId: businessId,
            onUpdate: { [weak self] data in
                DispatchQueue.main.async {
                    self?.applyFirestoreBusinessData(data)
                }
            },
            onError: { errorMessage in
                DispatchQueue.main.async {
                    onError?(errorMessage)
                }
            }
        )
    }
    
    func stopBusinessLiveSync() {
        liveSyncService.stopListening()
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
