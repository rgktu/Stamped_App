import SwiftUI

struct AccountSelectionView: View {
    @EnvironmentObject var vm: AuthViewModel
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        ZStack {
            RotatingBackgroundView()
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                titleSection
                
                VStack(spacing: 16) {
                    SelectionCard(
                        title: "Ich bin Kunde",
                        description: "Ich möchte Stempel sammeln und Belohnungen erhalten.",
                        icon: "person.fill",
                        color: brandBrown,
                        isLoading: vm.isLoading
                    ) {
                        withAnimation(.spring()) {
                            vm.finishAsCustomer()
                        }
                    }
                    
                    SelectionCard(
                        title: "Ich bin Inhaber",
                        description: "Ich möchte mein Geschäft registrieren und Stempel vergeben.",
                        icon: "briefcase.fill",
                        color: Color(red: 0.3, green: 0.2, blue: 0.1),
                        isLoading: vm.isLoading
                    ) {
                        withAnimation(.spring()) {
                            vm.startBusinessOnboardingAfterSelection()
                        }
                    }
                }
                
                if let errorMessage = vm.errorMessage {
                    errorBox(errorMessage)
                }
                
                Text("Du kannst später im Profil ein Geschäft hinzufügen oder verwalten.")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 10)
            }
            .padding(30)
            .background(Color.white)
            .cornerRadius(25)
            .shadow(color: .black.opacity(0.1), radius: 20, x: 0, y: 10)
            .padding(.horizontal, 20)
        }
    }
    
    private var titleSection: some View {
        VStack(spacing: 10) {
            Text("Herzlich Willkommen bei Stamply!")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
            
            Text("Wie möchtest du Stamply nutzen?")
                .font(.subheadline)
                .foregroundColor(.gray)
        }
    }
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.red)
                .padding(.top, 1)
            
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(.red)
                .lineSpacing(3)
                .multilineTextAlignment(.leading)
            
            Spacer()
        }
        .padding(13)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
    }
}

// MARK: - Selection Card

struct SelectionCard: View {
    let title: String
    let description: String
    let icon: String
    let color: Color
    let isLoading: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: {
            guard !isLoading else { return }
            action()
        }) {
            HStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.1))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: icon)
                        .foregroundColor(color)
                        .font(.title3)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.black)
                    
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
                
                if isLoading {
                    ProgressView()
                        .scaleEffect(0.85)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.gray.opacity(0.35))
                }
            }
            .padding()
            .background(Color.white)
            .cornerRadius(15)
            .overlay(
                RoundedRectangle(cornerRadius: 15)
                    .stroke(Color.black.opacity(0.06), lineWidth: 1)
            )
            .opacity(isLoading ? 0.75 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
    }
}
