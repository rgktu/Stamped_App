import SwiftUI

struct CustomerOnboardingView: View {
    @EnvironmentObject var authVM: AuthViewModel
    
    @AppStorage("isLoggedIn") private var isLoggedIn = false
    @AppStorage("selectedMainTab") private var selectedMainTab = 0
    
    @State private var selectedInterest: String = "Alle"
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private let interests = [
        "Alle",
        "Café",
        "Bäckerei",
        "Restaurant",
        "Beauty",
        "Fashion",
        "Technik"
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 28) {
                    introCard
                    
                    interestCard
                    
                    infoCard
                    
                    startButton
                    
                    Spacer(minLength: 80)
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Button(action: {
                withAnimation(.spring()) {
                    authVM.accountType = .undecided
                    authVM.didRegister = true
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
                
                Text("Vervollständige dein Profil, damit du Stempelkarten und Angebote passend zu dir findest.")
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
    
    // MARK: - Interests
    
    private var interestCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 9) {
                Image(systemName: "sparkles")
                    .foregroundColor(brandBrown)
                
                Text("Interessen")
                    .font(.system(size: 20, weight: .bold))
            }
            
            Text("Wähle aus, was dich am meisten interessiert. Das ist erstmal nur fürs Frontend und wird später mit Empfehlungen verbunden.")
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
                
                Text("Nach dem Start kommst du direkt in die App. Name und E-Mail wurden bereits aus der Registrierung übernommen.")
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
    }
    
    private func finishCustomerOnboarding() {
        selectedMainTab = 0
        
        withAnimation(.spring()) {
            authVM.finishAsCustomer()
            isLoggedIn = true
        }
    }
}
