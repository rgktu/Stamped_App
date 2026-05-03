import SwiftUI

struct CustomerListView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var searchText = ""
    @State private var selectedFilter: CustomerFilter = .all
    @State private var customerToDelete: BusinessCustomer? = nil
    @State private var showDeleteAlert = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var searchedCustomers: [BusinessCustomer] {
        businessStore.customers.filter { customer in
            searchText.isEmpty ||
            customer.name.localizedCaseInsensitiveContains(searchText) ||
            customer.email.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    private var displayedCustomers: [BusinessCustomer] {
        switch selectedFilter {
        case .all:
            return searchedCustomers
            
        case .mostStamps:
            return searchedCustomers.sorted { $0.stampsCollected > $1.stampsCollected }
            
        case .regulars:
            return searchedCustomers.filter { customer in
                customer.stampsCollected >= 10 || customer.rewardsRedeemed > 0
            }
        }
    }
    
    private var totalStamps: Int {
        businessStore.customers.reduce(0) { $0 + $1.stampsCollected }
    }
    
    private var totalRewards: Int {
        businessStore.customers.reduce(0) { $0 + $1.rewardsRedeemed }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    summaryCard
                    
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
                                } label: {
                                    CustomerRow(
                                        customer: customer,
                                        requiredStamps: requiredStampsForProgress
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
            businessStore.syncStats()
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
            Text("Dieser Kunde wird wirklich aus deiner lokalen Kundenliste entfernt.")
        }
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
                    
                    Text("Aktive Kunden deines Geschäfts")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                }
                
                Spacer()
            }
            
            Divider()
            
            HStack {
                MiniCustomerStat(title: "STEMPEL", value: "\(totalStamps)")
                
                Spacer()
                
                MiniCustomerStat(title: "BELOHNUNGEN", value: "\(totalRewards)")
                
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
        }
    }
    
    private var regularCustomerCount: Int {
        businessStore.customers.filter {
            $0.stampsCollected >= 10 || $0.rewardsRedeemed > 0
        }.count
    }
    
    private var requiredStampsForProgress: Int {
        let activeCard = businessStore.stampCards.first { $0.isActive && !$0.isDraft }
        return activeCard?.requiredStamps ?? 10
    }
}

// MARK: - Customer Detail

struct CustomerDetailView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Environment(\.dismiss) private var dismiss
    
    let customerId: UUID
    
    @State private var showDeleteAlert = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var customer: BusinessCustomer? {
        businessStore.customers.first { $0.id == customerId }
    }
    
    private var activeStampCard: StampCard? {
        businessStore.stampCards.first { $0.isActive && !$0.isDraft }
    }
    
    private var requiredStamps: Int {
        activeStampCard?.requiredStamps ?? 10
    }
    
    private var progressStamps: Int {
        guard let customer else { return 0 }
        
        if requiredStamps <= 0 {
            return 0
        }
        
        let rest = customer.stampsCollected % requiredStamps
        
        if customer.stampsCollected > 0 && rest == 0 {
            return requiredStamps
        }
        
        return rest
    }
    
    private var progressValue: Double {
        guard requiredStamps > 0 else { return 0 }
        return Double(progressStamps) / Double(requiredStamps)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            detailHeader
            
            if let customer {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {
                        profileCard(customer)
                        
                        progressCard(customer)
                        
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
            Text("Dieser Kunde wird wirklich aus deiner lokalen Kundenliste entfernt.")
        }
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
                
                if progressStamps >= requiredStamps {
                    Text("Belohnung bereit")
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
        let missing = max(requiredStamps - progressStamps, 0)
        
        if missing == 0 {
            return "Dieser Kunde kann eine Belohnung erhalten."
        }
        
        if missing == 1 {
            return "Noch 1 Stempel bis zur nächsten Belohnung."
        }
        
        return "Noch \(missing) Stempel bis zur nächsten Belohnung."
    }
    
    private func statsGrid(_ customer: BusinessCustomer) -> some View {
        HStack(spacing: 12) {
            DetailStatCard(
                title: "STEMPEL",
                value: "\(customer.stampsCollected)",
                icon: "ticket.fill"
            )
            
            DetailStatCard(
                title: "BELOHNUNGEN",
                value: "\(customer.rewardsRedeemed)",
                icon: "gift.fill"
            )
        }
    }
    
    private func infoCard(_ customer: BusinessCustomer) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Kundeninformationen")
                .font(.system(size: 19, weight: .bold))
            
            DetailInfoRow(label: "Letzter Besuch", value: customer.lastVisitText)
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
        if customer.rewardsRedeemed > 0 {
            return "Stammkunde"
        }
        
        if customer.stampsCollected >= requiredStamps {
            return "Belohnung bereit"
        }
        
        if customer.stampsCollected > 0 {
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
}

// MARK: - Row

struct CustomerRow: View {
    let customer: BusinessCustomer
    let requiredStamps: Int
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var progressStamps: Int {
        if requiredStamps <= 0 {
            return 0
        }
        
        let rest = customer.stampsCollected % requiredStamps
        
        if customer.stampsCollected > 0 && rest == 0 {
            return requiredStamps
        }
        
        return rest
    }
    
    private var progressValue: Double {
        guard requiredStamps > 0 else { return 0 }
        return Double(progressStamps) / Double(requiredStamps)
    }
    
    private var progressText: String {
        if progressStamps >= requiredStamps {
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
                            .frame(width: max(8, geometry.size.width * progressValue))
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

// MARK: - Small Components

enum CustomerFilter: String, CaseIterable, Identifiable {
    case all
    case mostStamps
    case regulars
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .all:
            return "Alle"
        case .mostStamps:
            return "Meiste Stempel"
        case .regulars:
            return "Stammkunden"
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
