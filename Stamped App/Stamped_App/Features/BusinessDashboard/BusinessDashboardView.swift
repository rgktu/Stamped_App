import SwiftUI
import UIKit

struct BusinessDashboardView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var showScanner = false
    @State private var isCheckingBusinessStatus = true
    @State private var businessStatusError: String? = nil
    @State private var isPublishingUpdating = false
    
    private let businessService = BusinessService()
    private let automationSetupService = BusinessAutomationSetupService()
    private let businessContentService = BusinessContentService()
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var activeCustomersCount: Int {
        businessStore.customers.count
    }
    
    private var employeesCount: Int {
        businessStore.employees.count
    }
    
    private var pendingInvitationsCount: Int {
        businessStore.employeeInvitations.filter { invitation in
            invitation.status.localizedCaseInsensitiveContains("Ausstehend") ||
            invitation.status.localizedCaseInsensitiveContains("pending")
        }.count
    }
    
    private var activeStampCardsCount: Int {
        businessStore.activeStampCard == nil ? 0 : 1
    }
    
    private var activeOffersCount: Int {
        businessStore.offers.filter { $0.isActive && !$0.isExpired }.count
    }
    
    private var totalRewardsRedeemed: Int {
        businessStore.customers.reduce(0) { $0 + $1.rewardsRedeemed }
    }
    
    private var totalCustomerStamps: Int {
        businessStore.customers.reduce(0) { $0 + $1.stampsCollected }
    }
    
    private var dashboardActivities: [DashboardActivity] {
        var activities: [DashboardActivity] = []
        
        if authVM.canManageBusiness {
            for card in businessStore.stampCards {
                activities.append(
                    DashboardActivity(
                        initials: "SK",
                        title: card.isDraft ? "Stempelkarte als Entwurf" : "Stempelkarte erstellt",
                        text: "\(card.title) • \(card.rewardText)",
                        date: card.createdAt,
                        icon: "ticket.fill"
                    )
                )
            }
            
            for offer in businessStore.offers {
                activities.append(
                    DashboardActivity(
                        initials: "AK",
                        title: offer.isActive ? "Angebot aktiv" : "Angebot pausiert",
                        text: "\(offer.title) • \(offer.type.rawValue)",
                        date: offer.createdAt,
                        icon: offer.type.iconName
                    )
                )
            }
            
            for invitation in businessStore.employeeInvitations {
                activities.append(
                    DashboardActivity(
                        initials: invitation.initials,
                        title: "Mitarbeiter eingeladen",
                        text: "\(invitation.email) • \(invitation.role)",
                        date: invitation.createdAt,
                        icon: "paperplane.fill"
                    )
                )
            }
        }
        
        for customer in businessStore.customers {
            activities.append(
                DashboardActivity(
                    initials: customer.initials,
                    title: "Kunde hinzugefügt",
                    text: "\(customer.name) • \(customer.stampsCollected) Stempel",
                    date: customer.joinedAt,
                    icon: "person.fill"
                )
            )
        }
        
        return activities.sorted { $0.date > $1.date }
    }
    
    var body: some View {
        Group {
            if isCheckingBusinessStatus {
                loadingStatusView
            } else if !businessStore.canAccessBusinessDashboard {
                BusinessAccessStatusScreen()
                    .environmentObject(authVM)
                    .environmentObject(businessStore)
            } else {
                dashboardContent
            }
        }
        .onAppear {

            Task {
                await automationSetupService.ensureBusinessBackendStructure(
                    businessId: authVM.businessId ?? ""
                )
            }

            businessContentService.refreshCustomerSegments(
                businessId: authVM.businessId
            )

            businessStore.syncStats()
            businessStore.refreshNextBillingDateIfNeeded()
            loadBusinessStatusFromFirestore()
            startLiveStatusSync()
            startContentLiveSync()
        }
        .onDisappear {
            businessStore.stopBusinessLiveSync()
            businessStore.stopBusinessContentLiveSync()

        }
        .fullScreenCover(isPresented: $showScanner) {
            KundenScanFlowView()
                .environmentObject(businessStore)
        }
    }
    
    // MARK: - Dashboard Content
    
    private var dashboardContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 26) {
                header
                
                if let businessStatusError {
                    errorBox(businessStatusError)
                }
                
                businessHeaderCard
                
                verifiedInfoCard
                
                publishingStatusCard
                
                roleInfoCard
                
                statsSection
                
                if authVM.canManageSubscription {
                    subscriptionCard
                }
                
                managementSection
                
                activitySection
                
                Spacer(minLength: 80)
            }
            .padding(.horizontal, 22)
            .padding(.top, 18)
            .padding(.bottom, 40)
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
    }
    
    // MARK: - Loading
    
    private var loadingStatusView: some View {
        ZStack {
            Color(.systemGray6).opacity(0.55).ignoresSafeArea()
            
            VStack(spacing: 16) {
                ProgressView()
                    .tint(brandBrown)
                    .scaleEffect(1.15)
                
                Text("Business-Status wird geprüft...")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.secondary)
            }
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text(authVM.isEmployeeAccount ? "Mitarbeiter Bereich" : "Geschäft Übersicht")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.primary)
            
            Spacer()
            
            Button(action: {
                loadBusinessStatusFromFirestore()
            }) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(brandBrown)
            }
            .disabled(isCheckingBusinessStatus)
            .opacity(isCheckingBusinessStatus ? 0.45 : 1.0)
        }
    }
    
    // MARK: - Firestore Status
    
    private func startLiveStatusSync() {
        businessStore.startBusinessLiveSync(
            businessId: authVM.businessId
        ) { errorMessage in
            businessStatusError = errorMessage
        }
    }

    private func startContentLiveSync() {
        businessStore.startBusinessContentLiveSync(
            businessId: authVM.businessId
        ) { errorMessage in
            businessStatusError = errorMessage
        }
    }
    
    private func loadBusinessStatusFromFirestore() {
        let cleanBusinessId = (authVM.businessId ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanBusinessId.isEmpty else {
            isCheckingBusinessStatus = false
            businessStatusError = "Es wurde keine Business-ID gefunden. Bitte logge dich neu ein."
            return
        }
        
        isCheckingBusinessStatus = true
        businessStatusError = nil
        
        businessService.fetchBusiness(businessId: cleanBusinessId) { result in
            DispatchQueue.main.async {
                isCheckingBusinessStatus = false
                
                switch result {
                case .success(let data):
                    businessStore.applyFirestoreBusinessData(data)
                    businessStatusError = nil
                    
                case .failure(let error):
                    businessStatusError = error.localizedDescription
                }
            }
        }
    }
    
    private func updatePublishedStatusInFirestore() {
        guard businessStore.canAccessBusinessDashboard else {
            businessStatusError = "Diese Funktion ist aktuell gesperrt."
            return
        }
        
        guard !isPublishingUpdating else {
            return
        }
        
        let shouldPublish = !businessStore.profile.isPublished
        
        if shouldPublish && !businessStore.canPublishFromApp {
            businessStatusError = businessStore.publishMissingReason.isEmpty
            ? "Dein Geschäft kann aktuell noch nicht veröffentlicht werden."
            : businessStore.publishMissingReason
            return
        }
        
        let oldValue = businessStore.profile.isPublished
        
        isPublishingUpdating = true
        businessStatusError = nil
        
        withAnimation(.spring()) {
            businessStore.profile.isPublished = shouldPublish
        }
        
        businessService.updateBusinessPublished(
            businessId: authVM.businessId,
            shouldPublish: shouldPublish
        ) { result in
            DispatchQueue.main.async {
                isPublishingUpdating = false
                
                switch result {
                case .success:
                    businessStatusError = nil
                    loadBusinessStatusFromFirestore()
                    
                case .failure(let error):
                    withAnimation(.spring()) {
                        businessStore.profile.isPublished = oldValue
                    }
                    
                    businessStatusError = error.localizedDescription
                }
            }
        }
    }
    
    // MARK: - Error Box
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.red)
                .padding(.top, 1)
            
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.red)
                .lineSpacing(3)
            
            Spacer()
        }
        .padding(13)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
    }
    
    // MARK: - Business Header
    
    private var businessHeaderCard: some View {
        ZStack(alignment: .bottomLeading) {
            businessCoverBackground
                .frame(height: 190)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            
            LinearGradient(
                colors: [
                    Color.black.opacity(0.02),
                    Color.black.opacity(0.45)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            
            VStack(alignment: .leading, spacing: 8) {
                Text(authVM.isEmployeeAccount ? "MITARBEITER ZUGANG" : "GESCHÄFT ÜBERSICHT")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(2)
                    .foregroundColor(.white.opacity(0.82))
                
                Text(displayBusinessName)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                
                HStack(spacing: 8) {
                    if !businessCategory.isEmpty {
                        Label(businessCategory, systemImage: "tag.fill")
                    }
                    
                    if !businessStore.profile.address.isEmpty {
                        Label("Standort hinterlegt", systemImage: "mappin.and.ellipse")
                    }
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.86))
            }
            .padding(22)
        }
        .shadow(color: Color.black.opacity(0.10), radius: 14, x: 0, y: 8)
    }
    
    @ViewBuilder
    private var businessCoverBackground: some View {
        if let data = businessStore.profile.coverImageData,
           let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
        } else if let coverImageURL = businessStore.profile.coverImageURL,
                  let url = URL(string: coverImageURL) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .empty:
                    ZStack {
                        defaultBusinessCoverGradient
                        
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.05)
                    }
                    
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                    
                case .failure:
                    defaultBusinessCoverGradient
                    
                @unknown default:
                    defaultBusinessCoverGradient
                }
            }
        } else {
            defaultBusinessCoverGradient
        }
    }

    private var defaultBusinessCoverGradient: some View {
        LinearGradient(
            colors: [
                brandBrown,
                brandBrown.opacity(0.70),
                Color(red: 0.86, green: 0.74, blue: 0.60)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    
    // MARK: - Verified Info
    
    private var verifiedInfoCard: some View {
        HStack(alignment: .top, spacing: 13) {
            RoundedRectangle(cornerRadius: 15)
                .fill(Color.green.opacity(0.14))
                .frame(width: 48, height: 48)
                .overlay(
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundColor(.green)
                )
            
            VStack(alignment: .leading, spacing: 5) {
                Text("Freigeschaltet")
                    .font(.system(size: 17, weight: .bold))
                
                Text("Dein Geschäft wurde im Admin-System freigegeben und dein Abo ist aktiv. Du kannst jetzt alle Business-Funktionen nutzen.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            
            Spacer()
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 5)
    }
    
    // MARK: - Publish Status
    
    private var publishingStatusCard: some View {
        BusinessPublishingStatusCard(
            isPublished: businessStore.profile.isPublished,
            canPublish: businessStore.canPublishFromApp,
            missingReason: businessStore.publishMissingReason,
            isLoading: isPublishingUpdating,
            onToggle: {
                updatePublishedStatusInFirestore()
            }
        )
    }
    
    // MARK: - Role Info
    
    private var roleInfoCard: some View {
        HStack(alignment: .top, spacing: 13) {
            RoundedRectangle(cornerRadius: 15)
                .fill(roleColor.opacity(0.14))
                .frame(width: 48, height: 48)
                .overlay(
                    Image(systemName: roleIcon)
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundColor(roleColor)
                )
            
            VStack(alignment: .leading, spacing: 5) {
                Text(authVM.roleTitle)
                    .font(.system(size: 17, weight: .bold))
                
                Text(roleDescription)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            
            Spacer()
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 5)
    }
    
    private var roleColor: Color {
        authVM.isEmployeeAccount ? .orange : brandBrown
    }
    
    private var roleIcon: String {
        authVM.isEmployeeAccount ? "person.badge.key.fill" : "checkmark.seal.fill"
    }
    
    private var roleDescription: String {
        if authVM.isEmployeeAccount {
            return "Du kannst Kunden scannen, Stempel vergeben und Kundendaten einsehen."
        }
        
        return "Du hast vollen Zugriff auf Geschäftsprofil, Abo, Stempelkarten, Angebote, Mitarbeiter, Kunden und Scanner."
    }
    
    // MARK: - Stats
    
    private var statsSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                DashboardStatCard(
                    icon: "person.2.fill",
                    title: "Kunden",
                    value: "\(activeCustomersCount)",
                    subtitle: "Aktive Kunden",
                    subtitleColor: .blue
                )
                
                DashboardStatCard(
                    icon: "ticket.fill",
                    title: "Stempel",
                    value: "\(totalCustomerStamps)",
                    subtitle: "Gesamt gesammelt",
                    subtitleColor: .purple
                )
                
                DashboardStatCard(
                    icon: "gift.fill",
                    title: "Belohnungen",
                    value: "\(totalRewardsRedeemed)",
                    subtitle: "Eingelöst",
                    subtitleColor: .green
                )
                
                if authVM.canManageBusiness {
                    DashboardStatCard(
                        icon: "megaphone.fill",
                        title: "Angebote",
                        value: "\(activeOffersCount)",
                        subtitle: "Aktive Aktionen",
                        subtitleColor: .orange
                    )
                    
                    DashboardStatCard(
                        icon: "rectangle.stack.fill",
                        title: "Karte",
                        value: "\(activeStampCardsCount)",
                        subtitle: activeStampCardsCount == 1 ? "Aktiv" : "Fehlt",
                        subtitleColor: brandBrown
                    )
                }
            }
            .padding(.vertical, 2)
        }
    }
    
    // MARK: - Subscription
    
    private var subscriptionCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 12) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(brandBrown.opacity(0.12))
                    .frame(width: 52, height: 52)
                    .overlay(
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 23, weight: .semibold))
                            .foregroundColor(brandBrown)
                    )
                
                VStack(alignment: .leading, spacing: 5) {
                    Text("\(businessStore.subscription.planName) Aktiv")
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundColor(brandBrown)
                    
                    Text(nextBillingText)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .lineSpacing(3)
                }
                
                Spacer()
            }
            
            Divider()
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ZAHLUNGSMETHODE")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.2)
                        .foregroundColor(.gray)
                    
                    Text(paymentMethodText)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                }
                
                Spacer()
                
                NavigationLink(
                    destination: SubscriptionManagementView()
                        .environmentObject(businessStore)
                        .environmentObject(authVM)
                ) {
                    Text("Verwalten")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 13)
                        .background(brandBrown)
                        .cornerRadius(22)
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 0.96, green: 0.94, blue: 0.92))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(brandBrown.opacity(0.35), lineWidth: 1)
        )
        .cornerRadius(24)
    }
    
    // MARK: - Management
    
    private var managementSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Management")
                .font(.system(size: 28, weight: .bold, design: .rounded))
            
            if authVM.canManageBusiness {
                adminManagementGrid
            } else {
                employeeManagementGrid
            }
        }
    }
    
    private var adminManagementGrid: some View {
        VStack(spacing: 16) {
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 16),
                    GridItem(.flexible(), spacing: 16)
                ],
                spacing: 16
            ) {
                NavigationLink(destination: StampCardsView().environmentObject(businessStore)) {
                    ManagementCard(
                        icon: "ticket.fill",
                        color: .purple,
                        title: "Stempelkarte",
                        subtitle: businessStore.activeStampCard == nil ? "Noch keine Karte" : "Karte verwalten"
                    )
                }
                .buttonStyle(.plain)

                NavigationLink(destination: OfferManagementView().environmentObject(businessStore)) {
                    ManagementCard(
                        icon: "megaphone.fill",
                        color: .orange,
                        title: "Angebote verwalten",
                        subtitle: "\(activeOffersCount) aktive Aktionen"
                    )
                }
                .buttonStyle(.plain)

                NavigationLink(
                    destination: PushCampaignsView()
                        .environmentObject(businessStore)
                        .environmentObject(authVM)
                ) {
                    ManagementCard(
                        icon: "paperplane.fill",
                        color: .blue,
                        title: "Push & Kampagnen",
                        subtitle: "Nachrichten planen"
                    )
                }
                .buttonStyle(.plain)

                NavigationLink(
                    destination: CustomerListView()
                        .environmentObject(businessStore)
                        .environmentObject(authVM)
                ) {
                    ManagementCard(
                        icon: "person.3.fill",
                        color: .green,
                        title: "Kundenliste",
                        subtitle: "\(activeCustomersCount) aktive Kunden"
                    )
                }
                .buttonStyle(.plain)

                NavigationLink(
                    destination: BusinessProfileEditView()
                        .environmentObject(businessStore)
                        .environmentObject(authVM)
                ) {
                    ManagementCard(
                        icon: "square.and.pencil",
                        color: brandBrown,
                        title: "Geschäftsprofil ändern",
                        subtitle: businessProfileSubtitle
                    )
                }
                .buttonStyle(.plain)

                NavigationLink(
                    destination: BusinessFollowersView()
                        .environmentObject(businessStore)
                        .environmentObject(authVM)
                ) {
                    ManagementCard(
                        icon: "heart.fill",
                        color: .red,
                        title: "Follower ansehen",
                        subtitle: "Gefolgte Kunden"
                    )
                }
                .buttonStyle(.plain)

                NavigationLink(
                    destination: AutomationSettingsView()
                        .environmentObject(businessStore)
                        .environmentObject(authVM)
                ) {
                    ManagementCard(
                        icon: "bolt.badge.clock.fill",
                        color: .purple,
                        title: "Automationen",
                        subtitle: "Nachrichten steuern"
                    )
                }
                .buttonStyle(.plain)

                NavigationLink(destination: EmployeeManagementView().environmentObject(businessStore).environmentObject(authVM)) {
                    ManagementCard(
                        icon: "person.badge.plus.fill",
                        color: .orange,
                        title: "Mitarbeiter verwalten",
                        subtitle: employeeSubtitle
                    )
                }
                .buttonStyle(.plain)
            }

            Button(action: openScannerIfAllowed) {
                ManagementWideCard(
                    icon: "qrcode.viewfinder",
                    color: brandBrown,
                    title: "Kunden-QR scannen",
                    subtitle: "Kunden identifizieren und Stempel vergeben."
                )
            }
            .buttonStyle(.plain)
        }
    }
    
    private var employeeManagementGrid: some View {
        VStack(spacing: 16) {
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 16),
                    GridItem(.flexible(), spacing: 16)
                ],
                spacing: 16
            ) {
                Button(action: openScannerIfAllowed) {
                    ManagementCard(
                        icon: "qrcode.viewfinder",
                        color: brandBrown,
                        title: "Kunden scannen",
                        subtitle: "Stempel vergeben"
                    )
                }
                .buttonStyle(.plain)
                
                NavigationLink(destination: CustomerListView().environmentObject(businessStore)) {
                    ManagementCard(
                        icon: "person.2.fill",
                        color: .green,
                        title: "Kundenliste",
                        subtitle: "\(activeCustomersCount) Kunden"
                    )
                }
                .buttonStyle(.plain)
            }
            
            EmployeeRestrictionInfoCard()
        }
    }
    
    private func openScannerIfAllowed() {
        guard businessStore.canAccessBusinessDashboard else {
            businessStatusError = "Der Scanner ist aktuell gesperrt."
            return
        }
        
        showScanner = true
    }
    
    // MARK: - Activities
    
    private var activitySection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Letzte Aktivitäten")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                
                Spacer()
                
                if !dashboardActivities.isEmpty {
                    Text("\(dashboardActivities.count)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(brandBrown)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(brandBrown.opacity(0.10))
                        .cornerRadius(18)
                }
            }
            
            if dashboardActivities.isEmpty {
                DashboardEmptyActivityView()
            } else {
                VStack(spacing: 12) {
                    ForEach(dashboardActivities.prefix(5)) { activity in
                        ActivityRow(
                            initials: activity.initials,
                            name: activity.title,
                            text: activity.text,
                            time: relativeDateText(activity.date),
                            icon: activity.icon
                        )
                    }
                }
            }
        }
    }
    
    // MARK: - Text Helpers
    
    private var displayBusinessName: String {
        let name = businessStore.profile.businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            return authVM.isEmployeeAccount ? "Geschäft – Mitarbeiter" : "Geschäft – Admin"
        }
        return authVM.isEmployeeAccount ? "\(name) – Mitarbeiter" : "\(name) – Admin"
    }
    
    private var businessCategory: String {
        businessStore.profile.category.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private var businessProfileSubtitle: String {
        businessCategory.isEmpty ? "Profil vervollständigen" : businessCategory
    }
    
    private var employeeSubtitle: String {
        pendingInvitationsCount > 0
        ? "\(employeesCount) aktiv • \(pendingInvitationsCount) offen"
        : "\(employeesCount) aktive Mitarbeiter"
    }
    
    private var nextBillingText: String {
        if businessStore.subscription.nextBillingDate.isEmpty {
            return "Noch kein Abrechnungsdatum hinterlegt."
        }
        
        if businessStore.currentSubscriptionPlan == .trial {
            return "Deine Testphase endet am \(businessStore.subscription.nextBillingDate)."
        }
        
        return "Nächste Abrechnung am \(businessStore.subscription.nextBillingDate)."
    }
    
    private var paymentMethodText: String {
        if businessStore.subscription.paymentLastDigits.isEmpty {
            return "Keine Zahlungsmethode"
        }
        
        return "\(businessStore.subscription.paymentMethodName) •••• \(businessStore.subscription.paymentLastDigits)"
    }
    
    private func relativeDateText(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Models

private struct DashboardActivity: Identifiable {
    let id = UUID()
    let initials: String
    let title: String
    let text: String
    let date: Date
    let icon: String
}

// MARK: - Publish Card

struct BusinessPublishingStatusCard: View {
    let isPublished: Bool
    let canPublish: Bool
    let missingReason: String
    let isLoading: Bool
    let onToggle: () -> Void
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 13) {
                RoundedRectangle(cornerRadius: 15)
                    .fill(statusColor.opacity(0.14))
                    .frame(width: 48, height: 48)
                    .overlay(
                        Image(systemName: statusIcon)
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundColor(statusColor)
                    )
                
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(statusTitle)
                            .font(.system(size: 17, weight: .bold))
                        
                        Text(isPublished ? "ONLINE" : "OFFLINE")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(isPublished ? .green : .orange)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background((isPublished ? Color.green : Color.orange).opacity(0.12))
                            .cornerRadius(10)
                    }
                    
                    Text(statusDescription)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .lineSpacing(3)
                }
                
                Spacer()
            }
            
            Button(action: onToggle) {
                HStack {
                    if isLoading {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.85)
                        
                        Text("Wird gespeichert...")
                    } else {
                        Image(systemName: isPublished ? "eye.slash.fill" : "eye.fill")
                        Text(isPublished ? "Geschäft offline nehmen" : "Geschäft veröffentlichen")
                    }
                }
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(buttonColor)
                .cornerRadius(16)
            }
            .buttonStyle(.plain)
            .disabled(isLoading || (!canPublish && !isPublished))
            .opacity((canPublish || isPublished) ? 1.0 : 0.45)
            
            if !canPublish && !isPublished {
                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.orange)
                        .padding(.top, 1)
                    
                    Text(missingReason)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.orange)
                        .lineSpacing(3)
                    
                    Spacer()
                }
                .padding(12)
                .background(Color.orange.opacity(0.08))
                .cornerRadius(14)
            }
        }
        .padding(18)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 6)
    }
    
    private var statusTitle: String {
        isPublished ? "Dein Geschäft ist online" : "Dein Geschäft ist noch nicht online"
    }
    
    private var statusDescription: String {
        if isPublished {
            return "Kunden können dein Geschäft aktuell auf der Home-Seite und in der Suche sehen."
        }
        
        return "Dein Geschäft ist gespeichert, aber noch nicht öffentlich sichtbar."
    }
    
    private var statusIcon: String {
        isPublished ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
    }
    
    private var statusColor: Color {
        isPublished ? .green : .orange
    }
    
    private var buttonColor: Color {
        isPublished ? Color.red.opacity(0.85) : brandBrown
    }
}

// MARK: - Components

struct DashboardStatCard: View {
    let icon: String
    let title: String
    let value: String
    let subtitle: String
    let subtitleColor: Color
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundColor(brandBrown)
                
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.gray)
                    .lineLimit(1)
            }
            
            Text(value)
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
            
            Text(subtitle)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(subtitleColor)
                .lineLimit(1)
        }
        .frame(width: 145, alignment: .leading)
        .padding(18)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 8)
    }
}

struct ManagementCard: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            RoundedRectangle(cornerRadius: 16)
                .fill(color.opacity(0.18))
                .frame(width: 52, height: 52)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundColor(color)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.80)
                
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
                    .lineLimit(2)
                    .minimumScaleFactor(0.80)
            }
            
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(height: 138)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
}

struct ManagementWideCard: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
    
    var body: some View {
        HStack(spacing: 18) {
            RoundedRectangle(cornerRadius: 20)
                .fill(color.opacity(0.14))
                .frame(width: 68, height: 68)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundColor(color)
                )
            
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                
                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
                    .lineLimit(2)
            }
            
            Spacer()
            
            
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 8)
    }
}

struct EmployeeRestrictionInfoCard: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.orange)
            
            Text("Als Mitarbeiter hast du Zugriff auf Scanner und Kundenliste. Abo, Geschäftsprofil, Stempelkarten, Angebote und Mitarbeiterverwaltung bleiben dem Admin vorbehalten.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .lineSpacing(3)
        }
        .padding(16)
        .background(Color.orange.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.orange.opacity(0.15), lineWidth: 1)
        )
        .cornerRadius(18)
    }
}

struct ActivityRow: View {
    let initials: String
    let name: String
    let text: String
    let time: String
    let icon: String
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(spacing: 15) {
            Circle()
                .fill(brandBrown.opacity(0.18))
                .frame(width: 58, height: 58)
                .overlay(
                    ZStack {
                        Text(initials)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(brandBrown)
                        
                        Image(systemName: icon)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(brandBrown)
                            .offset(x: 18, y: 18)
                    }
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(text)
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            
            Spacer()
            
            Text(time)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.gray)
                .lineLimit(1)
        }
        .padding(15)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.025), radius: 8, x: 0, y: 4)
    }
}

struct DashboardEmptyActivityView: View {
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "clock.badge.questionmark")
                .font(.system(size: 36, weight: .semibold))
                .foregroundColor(brandBrown.opacity(0.55))
            
            Text("Noch keine Aktivitäten")
                .font(.system(size: 19, weight: .bold))
            
            Text("Sobald du Stempelkarten erstellst, Angebote veröffentlichst, Mitarbeiter einlädst oder Kunden Stempel sammeln, erscheint es hier.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 34)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 5)
    }
}
