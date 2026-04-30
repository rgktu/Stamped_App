//
//  StampsView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 30.04.26.
//

import SwiftUI

struct StampsView: View {
    let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22) // Dein Braun
    let successColor = Color(red: 0.12, green: 0.69, blue: 0.47) // Das Grün vom Screenshot
    
    var body: some View {
        ZStack {
            // Hintergrund (Passend zu deiner HomeView)
            Color(.systemGroupedBackground).ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 25) {
                    
                    // --- TITEL ---
                    Text("Meine Stempel")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .padding(.horizontal)
                        .padding(.top, 20)
                    
                    // --- STATUS CARDS ---
                    HStack(spacing: 15) {
                        StatusCard(title: "ALLE STEMPEL", value: "4", bgColor: brandColor.opacity(0.1))
                        StatusCard(title: "BEREIT ZUM EINSAMMELN", value: "1 Gewinn", bgColor: successColor.opacity(0.1), textColor: successColor)
                    }
                    .padding(.horizontal)
                    
                    Text("STAMPS")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                    
                    // --- STEMPEL LISTE ---
                    VStack(spacing: 20) {
                        // Karte 1: Bäckerei Schmidt
                        StampProgressCard(
                            name: "Bäckerei Schmidt",
                            stamps: 7,
                            total: 10,
                            imageName: "bakery1", // Ersetze durch deine Assets
                            color: brandColor
                        )
                        
                        // Karte 2: Café Central
                        StampProgressCard(
                            name: "Café Central",
                            stamps: 3,
                            total: 5,
                            imageName: "coffee1",
                            color: brandColor
                        )
                        
                        // Karte 3: GEWINN KARTE (Süße Ecke)
                        RewardReadyCard(
                            name: "Süße Ecke",
                            stamps: 10,
                            total: 10,
                            imageName: "cake1",
                            color: successColor
                        )
                        
                        // Karte 4: Bäckerei Müller
                        StampProgressCard(
                            name: "Bäckerei Müller",
                            stamps: 3,
                            total: 10,
                            imageName: "bakery2",
                            color: brandColor
                        )
                    }
                    .padding(.horizontal)
                    
                    Color.clear.frame(height: 100) // Platz für TabBar
                }
            }
        }
    }
}

// MARK: - Subviews

struct StatusCard: View {
    let title: String
    let value: String
    let bgColor: Color
    var textColor: Color = .black
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(textColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(bgColor)
        .cornerRadius(20)
    }
}

struct StampProgressCard: View {
    let name: String
    let stamps: Int
    let total: Int
    let imageName: String
    let color: Color
    
    var progress: Double { Double(stamps) / Double(total) }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 15) {
                // Logo Platzhalter
                RoundedRectangle(cornerRadius: 15)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 60, height: 60)
                    .overlay(Text("🥖")) // Hier käme dein Image hin
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(name).font(.headline)
                    Text("\(stamps) von \(total) Stempel").font(.subheadline).foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(.gray)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("\(Int(progress * 100))% erreicht!").font(.caption).bold().foregroundColor(color)
                    Spacer()
                    Text("\(total - stamps) übrig").font(.caption).foregroundColor(.secondary)
                }
                
                // Progress Bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.gray.opacity(0.1))
                        Capsule().fill(color).frame(width: geo.size.width * CGFloat(progress))
                    }
                }
                .frame(height: 10)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(25)
        .shadow(color: Color.black.opacity(0.03), radius: 10, x: 0, y: 5)
    }
}

struct RewardReadyCard: View {
    let name: String
    let stamps: Int
    let total: Int
    let imageName: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 0) {
            // Badge oben rechts
            HStack {
                Spacer()
                Text("GEWINN ERREICHT")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(color)
                    .cornerRadius(10, corners: [.bottomLeft])
            }
            
            VStack(alignment: .leading, spacing: 15) {
                HStack(spacing: 15) {
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color.gray.opacity(0.2))
                        .frame(width: 60, height: 60)
                        .overlay(Text("🍰"))
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(name).font(.headline)
                        Text("\(stamps) von \(total) Stempel").font(.subheadline).foregroundColor(color).bold()
                    }
                }
                
                Button(action: {}) {
                    HStack {
                        Image(systemName: "gift.fill")
                        Text("Gewinn abholen")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(color)
                    .cornerRadius(15)
                }
            }
            .padding([.horizontal, .bottom])
        }
        .background(Color.white)
        .cornerRadius(25)
        .overlay(
            RoundedRectangle(cornerRadius: 25)
                .stroke(color.opacity(0.3), lineWidth: 2)
        )
        .shadow(color: color.opacity(0.1), radius: 10, x: 0, y: 5)
    }
}

// Hilfskonstruktion für abgerundete Ecken an spezifischen Seiten
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape( RoundedCorner(radius: radius, corners: corners) )
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

struct StampsView_Previews: PreviewProvider {
    static var previews: some View {
        StampsView()
    }
}

