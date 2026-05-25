import SwiftUI

struct CustomerOnboardingView: View {
    @EnvironmentObject var authVM: AuthViewModel
    
    @AppStorage("isLoggedIn") private var isLoggedIn = false
    @AppStorage("selectedMainTab") private var selectedMainTab = 0
    @AppStorage("customerOnboardingCompleted") private var customerOnboardingCompleted = false
    
    @AppStorage("user_name") private var storedUserName = ""
    @AppStorage("user_email") private var storedUserEmail = ""
    @AppStorage("customer_interest") private var storedCustomerInterest = "Alle"
    @AppStorage("customer_distance_radius") private var storedDistanceRadius = 5
    @AppStorage("customer_wants_notifications") private var storedWantsNotifications = true
    
    @State private var selectedInterest: String = "Alle"
    @State private var distanceRadius: Double = 5
    @State private var wantsNotifications = true
    @State private var preferredHour = 15
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private let interests = [
        "Alle",
        "Café",
        "Bäckerei",
        "Restaurant",
        "Bar",
        "Snack/Imbiss"
    ]
    
    private var displayName: String {
        let stored = storedUserName.trimmingCharacters(in: .whitespacesAndNewlines)
        let authName = authVM.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if !stored.isEmpty {
            return stored
        }
        
        if !authName.isEmpty {
            return authName
        }
        
        return "Dein Profil"
    }
    
    private var displayEmail: String {
        let stored = storedUserEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let authEmail = authVM.email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if !stored.isEmpty {
            return stored
        }
        
        if !authEmail.isEmpty {
            return authEmail
        }
        
        return "Keine E-Mail hinterlegt"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    introCard
                    
                    accountPreviewCard
                    
                    interestCard
                    
                    distanceCard
                    
                    notificationCard
                    
                    infoCard
                    
                    startButton
                    
                    Spacer(minLength: 90)
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
        .onAppear {
            loadStoredOnboardingData()
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Button(action: {
                withAnimation(.spring()) {
                    authVM.accountType = .undecided
                    authVM.didRegister = true
                    authVM.isLoggedIn = false
                    isLoggedIn = false
                }
            }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Kunden-Profil")
                .font(.system(size: 17, weight: .bold))
            
            Spacer()
            
            Color.clear.frame(width: 22, height: 22)
        }
        .padding(.horizontal, 22)
        .padding(.top, 18)
        .padding(.bottom, 14)
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    // MARK: - Intro
    
    private var introCard: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(brandBrown.opacity(0.12))
                    .frame(width: 96, height: 96)
                
                Image(systemName: "person.text.rectangle")
                    .font(.system(size: 42, weight: .semibold))
                    .foregroundColor(brandBrown)
            }
            
            VStack(spacing: 7) {
                Text("Fast geschafft!")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                
                Text("Richte dein Kundenprofil ein, damit Stempelkarten, Favoriten und Angebote später besser zu dir passen.")
                    .font(.system(size: 15))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
        }
        .padding(.vertical, 34)
        .padding(.horizontal, 22)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(26)
        .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 7)
    }
    
    // MARK: - Account Preview
    
    private var accountPreviewCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            OnboardingSectionTitle(
                icon: "person.crop.circle.fill",
                title: "Dein Konto"
            )
            
            HStack(spacing: 14) {
                Circle()
                    .fill(brandBrown.opacity(0.14))
                    .frame(width: 58, height: 58)
                    .overlay(
                        Text(initials)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(brandBrown)
                    )
                
                VStack(alignment: .leading, spacing: 5) {
                    Text(displayName)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    
                    Text(displayEmail)
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                
                Spacer()
            }
            
            Text("Diese Daten kannst du später unter „Konto verwalten“ ändern.")
                .font(.system(size: 13))
                .foregroundColor(.gray)
                .lineSpacing(3)
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 7)
    }
    
    private var initials: String {
        let parts = displayName.split(separator: " ")
        let letters = parts.prefix(2).compactMap { $0.first }
        return letters.isEmpty ? "K" : letters.map(String.init).joined().uppercased()
    }
    
    // MARK: - Interests
    
    private var interestCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            OnboardingSectionTitle(
                icon: "sparkles",
                title: "Interessen"
            )
            
            Text("Wähle aus, was dich am meisten interessiert. Später nutzen wir das für Empfehlungen und Angebote.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .lineSpacing(3)
            
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
            ) {
                ForEach(interests, id: \.self) { interest in
                    Button(action: {
                        withAnimation(.spring()) {
                            selectedInterest = interest
                        }
                    }) {
                        Text(interest)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(selectedInterest == interest ? .white : .primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(selectedInterest == interest ? brandBrown : Color(.systemGray6))
                            .cornerRadius(14)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 7)
    }
    
    // MARK: - Distance
    
    private var distanceCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            OnboardingSectionTitle(
                icon: "location.fill",
                title: "Umkreis"
            )
            
            Text("Lege fest, in welchem Umkreis du Geschäfte und Angebote entdecken möchtest.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .lineSpacing(3)
            
            HStack {
                Text("Umkreis")
                    .font(.system(size: 15, weight: .semibold))
                
                Spacer()
                
                Text("\(Int(distanceRadius)) km")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(brandBrown)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(brandBrown.opacity(0.10))
                    .cornerRadius(14)
            }
            
            Slider(value: $distanceRadius, in: 1...25, step: 1)
                .tint(brandBrown)
            
            HStack {
                Text("1 km")
                Spacer()
                Text("25 km")
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(.gray)
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 7)
    }
    
    // MARK: - Notifications
    
    private var notificationCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            OnboardingSectionTitle(
                icon: "bell.badge.fill",
                title: "Mitteilungen"
            )
            
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Angebote und Belohnungen erhalten")
                        .font(.system(size: 15, weight: .bold))
                    
                    Text("Du bekommst später Mitteilungen, wenn Favoriten neue Aktionen haben oder du eine Belohnung freischaltest.")
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                        .lineSpacing(3)
                }
                
                Spacer()
                
                Toggle("", isOn: $wantsNotifications)
                    .labelsHidden()
                    .tint(brandBrown)
                if wantsNotifications {

                    VStack(alignment: .leading, spacing: 10) {

                        Text("Bevorzugte Uhrzeit")
                            .font(.system(size: 14, weight: .bold))

                        Text("Benachrichtigungen nur zwischen 06:00 und 22:00 Uhr.")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)

                        Stepper(
                            "\(preferredHour):00 Uhr",
                            value: $preferredHour,
                            in: 6...22
                        )
                    }
                    .padding(.top, 10)
                }
            }
            
            Text("Die echte Push-Berechtigung verbinden wir später mit dem Backend und Apple Push Notifications.")
                .font(.system(size: 12))
                .foregroundColor(.gray.opacity(0.85))
                .lineSpacing(3)
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 7)
    }
    
    // MARK: - Info
    
    private var infoCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(brandBrown)
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 5) {
                Text("Dein Konto ist vorbereitet")
                    .font(.system(size: 15, weight: .bold))
                
                Text("Nach dem Start kommst du direkt in die App. Deine Auswahl speichern wir und zeigen diese Seite danach nicht erneut.")
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
                    .lineSpacing(3)
            }
            
            Spacer()
        }
        .padding(16)
        .background(brandBrown.opacity(0.08))
        .cornerRadius(18)
    }
    
    // MARK: - Start Button
    
    private var startButton: some View {
        Button(action: finishCustomerOnboarding) {
            HStack {
                Text("Profil erstellen & starten")
                Image(systemName: "arrow.right")
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(brandBrown)
            .cornerRadius(16)
            .shadow(color: brandBrown.opacity(0.22), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - Functions
    
    private func loadStoredOnboardingData() {
        selectedInterest = storedCustomerInterest
        distanceRadius = Double(storedDistanceRadius)
        wantsNotifications = storedWantsNotifications
    }
    
    private func finishCustomerOnboarding() {
        storedCustomerInterest = selectedInterest
        storedDistanceRadius = Int(distanceRadius)
        storedWantsNotifications = wantsNotifications
        UserDefaults.standard.set(
            preferredHour,
            forKey: "preferred_notification_hour"
        )
        
        customerOnboardingCompleted = true
        selectedMainTab = 0
        
        withAnimation(.spring()) {
            authVM.finishAsCustomer()
            authVM.didRegister = false
            authVM.isBusinessUpgradeFlow = false
            authVM.isLoggedIn = true
            isLoggedIn = true
        }
    }
}

// MARK: - Helper Components

struct OnboardingSectionTitle: View {
    let icon: String
    let title: String
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .foregroundColor(brandBrown)
            
            Text(title)
                .font(.system(size: 20, weight: .bold))
        }
    }
}
