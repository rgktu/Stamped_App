import SwiftUI

struct ProfilView: View {
    @Binding var isLoggedIn: Bool
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    // Synchronisierte Daten
    @AppStorage("user_name") private var userName = "Max Mustermann"
    @AppStorage("user_email") private var userEmail = "max.mustermann@example.com"
    @AppStorage("profile_image_data") private var profileImageData: Data?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 25) {
                    
                    Text("Profil")
                        .font(.system(size: 20, weight: .bold))
                        .padding(.top, 20)
                    
                    // --- PROFIL KARTE ---
                    VStack(spacing: 15) {
                        // Profilbild Anzeige (synchronisiert)
                        if let profileImageData, let uiImage = UIImage(data: profileImageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 100, height: 100)
                                .clipShape(Circle())
                        } else {
                            Circle()
                                .fill(activeColor.opacity(0.4))
                                .frame(width: 100, height: 100)
                                .overlay(
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 50))
                                        .foregroundColor(.white.opacity(0.7))
                                )
                        }
                        
                        VStack(spacing: 4) {
                            Text(userName)
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                            Text(userEmail)
                                .font(.subheadline)
                                .foregroundColor(.gray)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 30)
                    .background(Color.white)
                    .cornerRadius(30)
                    .padding(.horizontal)
                    .shadow(color: Color.black.opacity(0.03), radius: 15, x: 0, y: 10)

                    // --- EINSTELLUNGEN ---
                    VStack(alignment: .leading, spacing: 15) {
                        Text("EINSTELLUNGEN")
                            .font(.caption).bold()
                            .foregroundColor(.gray)
                            .tracking(1.0)
                            .padding(.horizontal, 25)
                        
                        VStack(spacing: 0) {
                            NavigationLink(destination: KontoVerwaltenView()) {
                                ProfileRow(icon: "person.fill", color: .blue, title: "Konto verwalten")
                            }
                            
                            Divider().padding(.leading, 60)
                            
                            ProfileRow(icon: "house.fill", color: .orange, title: "Geschäft registrieren")
                            Divider().padding(.leading, 60)
                            
                            ProfileRow(icon: "chart.bar.fill", color: .green, title: "Geschäft Übersicht")
                            Divider().padding(.leading, 60)
                            
                            ProfileRow(icon: "qrcode", color: activeColor, title: "QR-Code Scanner")
                            Divider().padding(.leading, 60)
                            
                            Button(action: {
                                withAnimation { isLoggedIn = false }
                            }) {
                                ProfileRow(icon: "rectangle.portrait.and.arrow.right", color: .red, title: "Abmelden", isLast: true)
                            }
                        }
                        .background(Color.white)
                        .cornerRadius(25)
                        .padding(.horizontal)
                        .shadow(color: Color.black.opacity(0.03), radius: 15, x: 0, y: 10)
                    }

                    // Footer
                    VStack(spacing: 4) {
                        Text("Version 1.0.8 (Build 2023.01)")
                            .font(.caption2)
                            .foregroundColor(.gray)
                        Text("DIGITALSTAMPS")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.gray.opacity(0.5))
                    }
                    .padding(.top, 10)
                    .padding(.bottom, 120)
                }
            }
            .background(Color(.systemGray6).opacity(0.5))
            .edgesIgnoringSafeArea(.bottom)
        }
    }
}

struct ProfileRow: View {
    let icon: String
    let color: Color
    let title: String
    var isLast: Bool = false
    
    var body: some View {
        HStack(spacing: 15) {
            ZStack {
                RoundedRectangle(cornerRadius: 10).fill(color.opacity(0.1)).frame(width: 36, height: 36)
                Image(systemName: icon).foregroundColor(color).font(.system(size: 16, weight: .semibold))
            }
            Text(title).foregroundColor(color == .red ? .red : .primary).font(.system(size: 16, weight: .medium))
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(.gray.opacity(0.3))
        }
        .padding(.horizontal, 20).padding(.vertical, 15).contentShape(Rectangle())
    }
}
