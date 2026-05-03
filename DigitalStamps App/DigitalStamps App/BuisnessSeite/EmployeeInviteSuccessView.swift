import SwiftUI

struct EmployeeInviteSuccessView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Binding var showInviteView: Bool
    
    let invitedEmail: String
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    Spacer(minLength: 80)
                    
                    ZStack {
                        Circle()
                            .stroke(brandBrown.opacity(0.15), lineWidth: 1)
                            .frame(width: 120, height: 120)
                        
                        Circle()
                            .fill(brandBrown)
                            .frame(width: 86, height: 86)
                            .overlay(
                                Image(systemName: "checkmark")
                                    .font(.system(size: 38, weight: .medium))
                                    .foregroundColor(.white)
                            )
                    }
                    
                    VStack(spacing: 22) {
                        Text("Einladung\nversendet!")
                            .font(.system(size: 34, weight: .medium, design: .rounded))
                            .multilineTextAlignment(.center)
                            .foregroundColor(.primary)
                        
                        Divider()
                            .padding(.horizontal, 70)
                        
                        VStack(spacing: 6) {
                            Text("Wir haben eine Einladung an")
                                .font(.system(size: 16))
                                .foregroundColor(.secondary)
                            
                            Text(invitedEmail)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(Color(red: 0.18, green: 0.44, blue: 0.50))
                                .lineLimit(2)
                                .minimumScaleFactor(0.75)
                            
                            Text("gesendet.")
                                .font(.system(size: 16))
                                .foregroundColor(.secondary)
                        }
                        .multilineTextAlignment(.center)
                    }
                    .padding(28)
                    .frame(maxWidth: .infinity)
                    .background(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(brandBrown.opacity(0.75), lineWidth: 1)
                    )
                    .cornerRadius(16)
                    .padding(.horizontal, 28)
                    .padding(.top, 34)
                    
                    Text("Die Einladung bleibt ausstehend, bis der Mitarbeiter den Link bestätigt und sich anmeldet.")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .padding(.horizontal, 38)
                        .padding(.top, 28)
                    
                    Spacer(minLength: 160)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button(action: {
                showInviteView = false
            }) {
                Text("ZURÜCK ZUR ÜBERSICHT")
                    .font(.system(size: 16, weight: .bold))
                    .tracking(0.5)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(brandBrown)
                    .cornerRadius(10)
            }
            .padding(.horizontal, 28)
            .padding(.top, 14)
            .padding(.bottom, 78)
            .background(
                LinearGradient(
                    colors: [
                        Color(.systemGray6).opacity(0),
                        Color(.systemGray6).opacity(0.95),
                        Color(.systemGray6)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
    }
    
    private var header: some View {
        HStack {
            Button(action: {
                showInviteView = false
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(.primary)
            }
            
            Spacer()
            
            Text("STATUS")
                .font(.system(size: 13, weight: .medium))
                .tracking(2)
                .foregroundColor(.gray)
            
            Spacer()
            
            Color.clear.frame(width: 22, height: 22)
        }
        .padding(.horizontal, 28)
        .padding(.top, 22)
    }
}
