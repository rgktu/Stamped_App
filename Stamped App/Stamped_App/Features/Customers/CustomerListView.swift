import SwiftUI
import UIKit

struct CustomerListView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var searchText = ""
    @State private var selectedFilter: CustomerFilter = .all
    @State private var customerToDelete: BusinessCustomer? = nil
    @State private var showDeleteAlert = false
    @State private var syncError: String? = nil
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var searchedCustomers: [BusinessCustomer] {
        businessStore.customers.filter { customer in
            searchText.isEmpty ||
            customer.name.localizedCaseInsensitiveContains(searchText) ||
            customer.email.localizedCaseInsensitiveContains(searchText) ||
            (customer.customerCode ?? "").localizedCaseInsensitiveContains(searchText)
        }
    }
    
    private var displayedCustomers: [BusinessCustomer] {
        switch selectedFilter {
        case .all:
            return searchedCustomers
            
        case .mostStamps:
            return searchedCustomers.sorted {
                $0.stampsCollected > $1.stampsCollected
            }
            
        case .regulars:
            return searchedCustomers.filter { customer in
                customer.stampsCollected >= requiredStampsForProgress ||
                customer.rewardsRedeemed > 0
            }
            
        case .active:
            return searchedCustomers.filter {
                customerSegment($0) == "active"
            }
            
        case .inactive14:
            return searchedCustomers.filter {
                customerSegment($0) == "inactive14"
            }
            
        case .inactive28:
            return searchedCustomers.filter {
                customerSegment($0) == "inactive28"
            }
            
        case .lostCustomer:
            return searchedCustomers.filter {
                customerSegment($0) == "lostCustomer"
            }
        }
    }
    
    private var totalStamps: Int {
        businessStore.customers.reduce(0) { $0 + $1.stampsCollected }
    }
    
    private var totalRewards: Int {
        businessStore.customers.reduce(0) { $0 + $1.rewardsRedeemed }
    }
    
    private var regularCustomerCount: Int {
        businessStore.customers.filter {
            $0.stampsCollected >= requiredStampsForProgress || $0.rewardsRedeemed > 0
        }.count
    }
    
    private var activeSegmentCount: Int {
        businessStore.customers.filter { customerSegment($0) == "active" }.count
    }
    
    private var inactiveSegmentCount: Int {
        businessStore.customers.filter {
            customerSegment($0) == "inactive14" ||
            customerSegment($0) == "inactive28" ||
            customerSegment($0) == "lostCustomer"
        }.count
    }
    
    private var requiredStampsForProgress: Int {
        businessStore.activeStampCard?.requiredStamps ?? 10
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    summaryCard
                    
                    if let syncError {
                        errorBox(syncError)
                    }
                    
                    searchBar
                    
                    filterBar
                    
                    if displayedCustomers.isEmpty {
                        emptyState
                    } else {
                        VStack(spacing: 12) {
                            ForEach(displayedCustomers) { customer in
                                NavigationLink {
                                    CustomerDetailView(customerId: customer.id)
                                        .environmentObject(businessStore)
                                        .environmentObject(authVM)
                                } label: {
                                    CustomerRow(
                                        customer: customer,
                                        requiredStamps: requiredStampsForProgress,
                                        progressStamps: progressStamps(for: customer),
                                        availableRewards: businessStore.availableRewards(for: customer.id)
                                    )
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        customerToDelete = customer
                                        showDeleteAlert = true
                                    } label: {
                                        Label("Kunde löschen", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                    
                    Spacer(minLength: 120)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .onAppear {
            businessStore.startBusinessContentLiveSync(
                businessId: authVM.businessId
            ) { errorMessage in
                syncError = errorMessage
            }
            
            businessStore.syncStats()
        }
        .onDisappear {
            businessStore.stopBusinessContentLiveSync()
        }
        .alert("Kunde löschen?", isPresented: $showDeleteAlert) {
            Button("Abbrechen", role: .cancel) {
                customerToDelete = nil
            }
            
            Button("Löschen", role: .destructive) {
                if let customerToDelete {
                    withAnimation(.spring()) {
                        businessStore.removeCustomer(customerToDelete)
                        businessStore.syncStats()
                    }
                }
                
                customerToDelete = nil
            }
        } message: {
            Text("Dieser Kunde wird wirklich aus deiner Kundenliste entfernt.")
        }
    }
    
    private func progressStamps(for customer: BusinessCustomer) -> Int {
        guard let activeCard = businessStore.activeStampCard else {
            return 0
        }
        
        let required = max(1, activeCard.requiredStamps)
        let redeemedStampValue = customer.rewardsRedeemed * required
        let currentProgress = max(0, customer.stampsCollected - redeemedStampValue)
        let rest = currentProgress % required
        let availableRewards = max((customer.stampsCollected / required) - customer.rewardsRedeemed, 0)
        
        if customer.stampsCollected > 0 && rest == 0 && availableRewards > 0 {
            return required
        }
        
        return rest
    }
    
    private func customerSegment(_ customer: BusinessCustomer) -> String {
        CustomerSegmentHelper.segment(for: customer.lastVisitText)
    }
    
    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Kundenliste")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.primary)
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 18)
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    private var summaryCard: some View {
        VStack(spacing: 18) {
            HStack(spacing: 16) {
                RoundedRectangle(cornerRadius: 18)
                    .fill(brandBrown.opacity(0.12))
                    .frame(width: 58, height: 58)
                    .overlay(
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(brandBrown)
                    )
                
                VStack(alignment: .leading, spacing: 5) {
                    Text("\(businessStore.customers.count) Kunden")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    
                    Text("Kunden, Segmente und Aktivitäten")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                }
                
                Spacer()
            }
            
            Divider()
            
            HStack {
                MiniCustomerStat(title: "AKTIV", value: "\(activeSegmentCount)")
                
                Spacer()
                
                MiniCustomerStat(title: "INAKTIV", value: "\(inactiveSegmentCount)")
                
                Spacer()
                
                MiniCustomerStat(title: "STAMMKUNDEN", value: "\(regularCustomerCount)")
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
    
    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 18))
                .foregroundColor(.gray)
            
            TextField("Kunden suchen...", text: $searchText)
                .font(.system(size: 15))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            
            if !searchText.isEmpty {
                Button(action: {
                    searchText = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray.opacity(0.45))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
    }
    
    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(CustomerFilter.allCases) { filter in
                    Button(action: {
                        withAnimation(.spring()) {
                            selectedFilter = filter
                        }
                    }) {
                        Text(filter.title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(selectedFilter == filter ? .white : .primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(selectedFilter == filter ? brandBrown : Color.white)
                            .cornerRadius(22)
                            .overlay(
                                RoundedRectangle(cornerRadius: 22)
                                    .stroke(Color.gray.opacity(0.15), lineWidth: selectedFilter == filter ? 0 : 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: emptyStateIcon)
                .font(.system(size: 42, weight: .semibold))
                .foregroundColor(brandBrown.opacity(0.55))
            
            Text(emptyStateTitle)
                .font(.system(size: 21, weight: .bold))
            
            Text(emptyStateText)
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 42)
        .frame(maxWidth: .infinity)
    }
    
    private var emptyStateIcon: String {
        if !searchText.isEmpty {
            return "magnifyingglass"
        }
        
        switch selectedFilter {
        case .all:
            return "person.crop.circle.badge.questionmark"
        case .mostStamps:
            return "ticket"
        case .regulars:
            return "star"
        case .active:
            return "checkmark.circle"
        case .inactive14:
            return "clock"
        case .inactive28:
            return "exclamationmark.circle"
        case .lostCustomer:
            return "person.crop.circle.badge.exclamationmark"
        }
    }
    
    private var emptyStateTitle: String {
        if !searchText.isEmpty {
            return "Keine Treffer"
        }
        
        switch selectedFilter {
        case .all:
            return "Noch keine Kunden"
        case .mostStamps:
            return "Noch keine Stempel"
        case .regulars:
            return "Noch keine Stammkunden"
        case .active:
            return "Keine aktiven Kunden"
        case .inactive14:
            return "Keine 14-Tage-inaktiven Kunden"
        case .inactive28:
            return "Keine 28-Tage-inaktiven Kunden"
        case .lostCustomer:
            return "Keine lange inaktiven Kunden"
        }
    }
    
    private var emptyStateText: String {
        if !searchText.isEmpty {
            return "Es wurde kein Kunde gefunden, der zu deiner Suche passt."
        }
        
        switch selectedFilter {
        case .all:
            return "Sobald Kunden bei dir Stempel sammeln, erscheinen sie hier automatisch."
        case .mostStamps:
            return "Sobald Kunden Stempel sammeln, kannst du sie hier nach Fortschritt sortieren."
        case .regulars:
            return "Kunden mit vielen Stempeln oder eingelösten Belohnungen erscheinen hier."
        case .active:
            return "Aktive Kunden erscheinen hier, sobald sie kürzlich bei dir aktiv waren."
        case .inactive14:
            return "Kunden, die seit etwa 14 Tagen inaktiv sind, erscheinen hier."
        case .inactive28:
            return "Kunden, die seit etwa 28 Tagen inaktiv sind, erscheinen hier."
        case .lostCustomer:
            return "Sehr lange inaktive Kunden erscheinen hier."
        }
    }
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.red)
            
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
}

// MARK: - Customer Detail

struct CustomerDetailView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    let customerId: UUID
    
    @State private var showDeleteAlert = false
    @State private var showStampSuccess = false
    @State private var showRewardSuccess = false
    @State private var showNoRewardAlert = false
    @State private var isProcessingAction = false
    @State private var actionError: String? = nil
    
    @State private var optimisticStampsCollected: Int? = nil
    @State private var optimisticRewardsRedeemed: Int? = nil
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var customer: BusinessCustomer? {
        businessStore.customers.first { $0.id == customerId }
    }
    
    private var activeStampCard: StampCard? {
        businessStore.activeStampCard
    }
    
    private var requiredStamps: Int {
        activeStampCard?.requiredStamps ?? 10
    }
    
    private var progressStamps: Int {
        guard let customer else { return 0 }
        
        let required = max(1, requiredStamps)
        let stampsCollected = displayedStampsCollected(for: customer)
        let rewardsRedeemed = displayedRewardsRedeemed(for: customer)
        let usedStamps = rewardsRedeemed * required
        let remainingStamps = max(0, stampsCollected - usedStamps)
        let rest = remainingStamps % required
        
        if stampsCollected > 0 && rest == 0 && availableRewards > 0 {
            return required
        }
        
        return rest
    }
    
    private var availableRewards: Int {
        guard let customer else { return 0 }
        
        let required = max(1, requiredStamps)
        let stampsCollected = displayedStampsCollected(for: customer)
        let rewardsRedeemed = displayedRewardsRedeemed(for: customer)
        let earnedRewards = stampsCollected / required
        
        return max(earnedRewards - rewardsRedeemed, 0)
    }
    
    private var progressValue: Double {
        guard requiredStamps > 0 else { return 0 }
        return min(Double(progressStamps) / Double(requiredStamps), 1.0)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            detailHeader
            
            if let customer {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {
                        profileCard(customer)
                        
                        if let actionError {
                            errorBox(actionError)
                        }
                        
                        progressCard(customer)
                        
                        actionCard(customer)
                        
                        statsGrid(customer)
                        
                        infoCard(customer)
                        
                        deleteButton
                        
                        Spacer(minLength: 80)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 18)
                    .padding(.bottom, 40)
                }
            } else {
                missingCustomerView
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .onAppear {
            businessStore.startBusinessContentLiveSync(
                businessId: authVM.businessId
            ) { errorMessage in
                actionError = errorMessage
            }
        }
        .onDisappear {
            businessStore.stopBusinessContentLiveSync()
        }
        .onChange(of: customer?.stampsCollected) { _, newValue in
            guard let optimisticStampsCollected else { return }
            
            if (newValue ?? 0) >= optimisticStampsCollected {
                self.optimisticStampsCollected = nil
            }
        }
        .onChange(of: customer?.rewardsRedeemed) { _, newValue in
            guard let optimisticRewardsRedeemed else { return }
            
            if (newValue ?? 0) >= optimisticRewardsRedeemed {
                self.optimisticRewardsRedeemed = nil
            }
        }
        .alert("Kunde löschen?", isPresented: $showDeleteAlert) {
            Button("Abbrechen", role: .cancel) { }
            
            Button("Löschen", role: .destructive) {
                if let customer {
                    businessStore.removeCustomer(customer)
                    businessStore.syncStats()
                }
                
                dismiss()
            }
        } message: {
            Text("Dieser Kunde wird wirklich aus deiner Kundenliste entfernt.")
        }
        .alert("Stempel hinzugefügt", isPresented: $showStampSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Der Stempel wurde dem Kundenkonto gutgeschrieben.")
        }
        .alert("Belohnung eingelöst", isPresented: $showRewardSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Die Belohnung wurde eingelöst. Der aktuelle Fortschritt wurde zurückgesetzt.")
        }
        .alert("Keine Belohnung verfügbar", isPresented: $showNoRewardAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Dieser Kunde hat aktuell noch keine einlösbare Belohnung.")
        }
    }
    
    private func displayedStampsCollected(for customer: BusinessCustomer) -> Int {
        max(customer.stampsCollected, optimisticStampsCollected ?? customer.stampsCollected)
    }
    
    private func displayedRewardsRedeemed(for customer: BusinessCustomer) -> Int {
        max(customer.rewardsRedeemed, optimisticRewardsRedeemed ?? customer.rewardsRedeemed)
    }
    
    private var detailHeader: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Kundendetails")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 18)
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    private func profileCard(_ customer: BusinessCustomer) -> some View {
        VStack(spacing: 14) {
            Circle()
                .fill(brandBrown.opacity(0.18))
                .frame(width: 88, height: 88)
                .overlay(
                    Text(customer.initials)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(brandBrown)
                )
            
            VStack(spacing: 5) {
                Text(customer.name)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                
                Text(customer.email.isEmpty ? "Keine E-Mail hinterlegt" : customer.email)
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                
                Text("Kunden-ID: \(customer.customerCode ?? "-")")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(brandBrown)
                
                CustomerSegmentBadge(lastVisitText: customer.lastVisitText)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .padding(.horizontal, 18)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
    
    private func progressCard(_ customer: BusinessCustomer) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("STEMPELFORTSCHRITT")
                        .font(.system(size: 12, weight: .bold))
                        .tracking(1.3)
                        .foregroundColor(.gray)
                    
                    Text(activeStampCard?.title ?? "Aktive Stempelkarte")
                        .font(.system(size: 19, weight: .bold))
                }
                
                Spacer()
                
                Text("\(progressStamps) / \(requiredStamps)")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(brandBrown)
            }
            
            ProgressView(value: progressValue)
                .tint(brandBrown)
                .scaleEffect(x: 1, y: 2.2, anchor: .center)
            
            HStack {
                Text(progressLabel)
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
                
                Spacer()
                
                if availableRewards > 0 {
                    Text("\(availableRewards)x Belohnung bereit")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(brandBrown)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(brandBrown.opacity(0.10))
                        .cornerRadius(14)
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
    
    private var progressLabel: String {
        if availableRewards > 0 {
            return "Dieser Kunde kann eine Belohnung erhalten."
        }
        
        let missing = max(requiredStamps - progressStamps, 0)
        
        if missing == 0 {
            return "Der Fortschritt wurde nach der Einlösung zurückgesetzt."
        }
        
        if missing == 1 {
            return "Noch 1 Stempel bis zur nächsten Belohnung."
        }
        
        return "Noch \(missing) Stempel bis zur nächsten Belohnung."
    }
    
    private func actionCard(_ customer: BusinessCustomer) -> some View {
        VStack(spacing: 12) {
            Button {
                addStamp(customer)
            } label: {
                HStack {
                    if isProcessingAction {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "plus.circle.fill")
                        Text("Stempel hinzufügen")
                    }
                }
            }
            .buttonStyle(CustomerDetailBrandButtonStyle(isEnabled: !isProcessingAction))
            .disabled(isProcessingAction)
            
            Button {
                redeemReward(customer)
            } label: {
                HStack {
                    if isProcessingAction {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "gift.fill")
                        Text("Belohnung einlösen")
                    }
                }
                .font(.headline)
                .foregroundColor(availableRewards > 0 && !isProcessingAction ? .white : .gray.opacity(0.65))
                .frame(maxWidth: .infinity)
                .padding()
                .background(availableRewards > 0 && !isProcessingAction ? brandBrown : Color.gray.opacity(0.12))
                .cornerRadius(15)
            }
            .disabled(availableRewards <= 0 || isProcessingAction)
            
            Text("Demo-Modus: Du kannst hier direkt stempeln oder einlösen. Parallel bleibt der QR-Scan weiterhin möglich.")
                .font(.system(size: 12))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(18)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
    
    private func addStamp(_ customer: BusinessCustomer) {
        guard let activeStampCard else {
            actionError = "Keine aktive Stempelkarte gefunden."
            return
        }
        
        isProcessingAction = true
        actionError = nil
        
        businessStore.addStampToCustomerRemote(customerId: customer.id) { success, errorMessage in
            DispatchQueue.main.async {
                isProcessingAction = false
                
                if success {
                    let stampsToAdd = max(1, activeStampCard.stampsPerPurchase)
                    let currentDisplayedTotal = displayedStampsCollected(for: customer)
                    let newDisplayedTotal = currentDisplayedTotal + stampsToAdd
                    
                    withAnimation(.spring()) {
                        optimisticStampsCollected = newDisplayedTotal
                    }
                    
                    businessStore.syncStats()
                    
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showStampSuccess = true
                } else {
                    actionError = errorMessage ?? "Der Stempel konnte nicht gespeichert werden."
                }
            }
        }
    }
    
    private func redeemReward(_ customer: BusinessCustomer) {
        guard activeStampCard != nil else {
            actionError = "Keine aktive Stempelkarte gefunden."
            return
        }
        
        guard availableRewards > 0 else {
            showNoRewardAlert = true
            return
        }
        
        isProcessingAction = true
        actionError = nil
        
        businessStore.redeemRewardForCustomerRemote(customerId: customer.id) { success, errorMessage in
            DispatchQueue.main.async {
                isProcessingAction = false
                
                if success {
                    let currentDisplayedRewards = displayedRewardsRedeemed(for: customer)
                    
                    withAnimation(.spring()) {
                        optimisticRewardsRedeemed = currentDisplayedRewards + 1
                    }
                    
                    businessStore.syncStats()
                    
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    showRewardSuccess = true
                } else {
                    actionError = errorMessage ?? "Die Belohnung konnte nicht eingelöst werden."
                }
            }
        }
    }
    
    private func statsGrid(_ customer: BusinessCustomer) -> some View {
        HStack(spacing: 12) {
            DetailStatCard(
                title: "GESAMT STEMPEL",
                value: "\(displayedStampsCollected(for: customer))",
                icon: "ticket.fill"
            )
            
            DetailStatCard(
                title: "EINGELÖST",
                value: "\(displayedRewardsRedeemed(for: customer))",
                icon: "gift.fill"
            )
        }
    }
    
    private func infoCard(_ customer: BusinessCustomer) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Kundeninformationen")
                .font(.system(size: 19, weight: .bold))
            
            DetailInfoRow(label: "Aktueller Fortschritt", value: "\(progressStamps) von \(requiredStamps)")
            DetailInfoRow(label: "Verfügbare Belohnungen", value: "\(availableRewards)")
            DetailInfoRow(label: "Letzter Besuch", value: customer.lastVisitText)
            DetailInfoRow(label: "Aktivitätsstatus", value: CustomerSegmentHelper.title(for: customer.lastVisitText))
            DetailInfoRow(label: "Kunde seit", value: formattedDate(customer.joinedAt))
            DetailInfoRow(label: "Status", value: customerStatus(customer))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
    
    private var deleteButton: some View {
        Button(role: .destructive) {
            showDeleteAlert = true
        } label: {
            Text("Kunde löschen")
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
    }
    
    private var missingCustomerView: some View {
        VStack(spacing: 14) {
            Spacer()
            
            Image(systemName: "person.crop.circle.badge.xmark")
                .font(.system(size: 44, weight: .semibold))
                .foregroundColor(brandBrown.opacity(0.55))
            
            Text("Kunde nicht gefunden")
                .font(.system(size: 21, weight: .bold))
            
            Text("Dieser Kunde wurde möglicherweise gelöscht.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
            
            Spacer()
        }
        .padding(24)
    }
    
    private func customerStatus(_ customer: BusinessCustomer) -> String {
        if availableRewards > 0 {
            return "Belohnung bereit"
        }
        
        if CustomerSegmentHelper.segment(for: customer.lastVisitText) != "active" {
            return CustomerSegmentHelper.title(for: customer.lastVisitText)
        }
        
        if displayedRewardsRedeemed(for: customer) > 0 {
            return "Stammkunde"
        }
        
        if progressStamps > 0 {
            return "Aktiv"
        }
        
        return "Neu"
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.red)
            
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
}

// MARK: - Row

struct CustomerRow: View {
    let customer: BusinessCustomer
    let requiredStamps: Int
    let progressStamps: Int
    let availableRewards: Int
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var segmentText: String {
        CustomerSegmentHelper.title(for: customer.lastVisitText)
    }
    
    private var segmentColor: Color {
        CustomerSegmentHelper.color(for: customer.lastVisitText)
    }
    
    private var progressValue: Double {
        guard requiredStamps > 0 else { return 0 }
        return Double(progressStamps) / Double(requiredStamps)
    }
    
    private var progressText: String {
        if availableRewards > 0 {
            return "Nächster Gratis!"
        }
        
        let percent = Int(progressValue * 100)
        return "\(percent)% vollständig"
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .top, spacing: 14) {
                Circle()
                    .fill(brandBrown.opacity(0.18))
                    .frame(width: 58, height: 58)
                    .overlay(
                        Text(customer.initials)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(brandBrown)
                    )
                
                VStack(alignment: .leading, spacing: 5) {
                    Text(customer.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Text(customer.email.isEmpty ? "Keine E-Mail hinterlegt" : customer.email)
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    
                    HStack(spacing: 6) {
                        Circle()
                            .fill(segmentColor)
                            .frame(width: 8, height: 8)
                        
                        Text(segmentText)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(segmentColor)
                    }
                    
                    Text("\(progressStamps) von \(requiredStamps) Stempel")
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.gray.opacity(0.35))
                    .padding(.top, 18)
            }
            
            VStack(spacing: 7) {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.systemGray5))
                        
                        Capsule()
                            .fill(brandBrown)
                            .frame(width: max(progressStamps > 0 ? 8 : 0, geometry.size.width * progressValue))
                    }
                }
                .frame(height: 8)
                
                HStack {
                    HStack(spacing: 8) {
                        Label("\(customer.stampsCollected)", systemImage: "ticket.fill")
                        Text("•")
                        Label("\(customer.rewardsRedeemed)", systemImage: "gift.fill")
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(brandBrown.opacity(0.85))
                    
                    Spacer()
                    
                    Text(progressText)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(brandBrown)
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.035), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Customer Segment Badge

struct CustomerSegmentBadge: View {
    let lastVisitText: String
    
    private var title: String {
        CustomerSegmentHelper.title(for: lastVisitText)
    }
    
    private var color: Color {
        CustomerSegmentHelper.color(for: lastVisitText)
    }
    
    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(color)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.10))
        .cornerRadius(14)
    }
}

// MARK: - Segment Helper

enum CustomerSegmentHelper {
    static func segment(for lastVisitText: String) -> String {
        let text = lastVisitText.lowercased()
        
        if text.contains("60") ||
            text.contains("2 monat") ||
            text.contains("lange") ||
            text.contains("verloren") {
            return "lostCustomer"
        }
        
        if text.contains("28") ||
            text.contains("1 monat") ||
            text.contains("monat") {
            return "inactive28"
        }
        
        if text.contains("14") ||
            text.contains("2 woche") ||
            text.contains("zwei woche") {
            return "inactive14"
        }
        
        return "active"
    }
    
    static func title(for lastVisitText: String) -> String {
        switch segment(for: lastVisitText) {
        case "inactive14":
            return "14 Tage inaktiv"
        case "inactive28":
            return "28 Tage inaktiv"
        case "lostCustomer":
            return "Lange inaktiv"
        default:
            return "Aktiv"
        }
    }
    
    static func color(for lastVisitText: String) -> Color {
        switch segment(for: lastVisitText) {
        case "inactive14":
            return .orange
        case "inactive28":
            return .red
        case "lostCustomer":
            return .black
        default:
            return .green
        }
    }
}

// MARK: - Small Components

enum CustomerFilter: String, CaseIterable, Identifiable {
    case all
    case mostStamps
    case regulars
    case active
    case inactive14
    case inactive28
    case lostCustomer
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .all:
            return "Alle"
        case .mostStamps:
            return "Meiste Stempel"
        case .regulars:
            return "Stammkunden"
        case .active:
            return "Aktiv"
        case .inactive14:
            return "14 Tage"
        case .inactive28:
            return "28 Tage"
        case .lostCustomer:
            return "Verloren"
        }
    }
}

struct MiniCustomerStat: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.gray)
            
            Text(value)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.primary)
        }
    }
}

struct DetailStatCard: View {
    let title: String
    let value: String
    let icon: String
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            RoundedRectangle(cornerRadius: 14)
                .fill(brandBrown.opacity(0.12))
                .frame(width: 46, height: 46)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundColor(brandBrown)
                )
            
            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
            
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.gray)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
}

struct DetailInfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 14))
                .foregroundColor(.gray)
            
            Spacer()
            
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
                .multilineTextAlignment(.trailing)
        }
    }
}

struct CustomerDetailBrandButtonStyle: ButtonStyle {
    var isEnabled: Bool = true
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                isEnabled
                ? Color(red: 0.45, green: 0.31, blue: 0.22)
                : Color.gray.opacity(0.35)
            )
            .cornerRadius(15)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
    }
}
