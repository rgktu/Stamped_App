//
//  MitteilungenView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 30.04.26.
//

import SwiftUI

struct MitteilungenView: View {
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // --- HEADER ---
            VStack(alignment: .leading, spacing: 5) {
                Text("Mitteilungen")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
            }
            .padding(.horizontal)
            .padding(.top, 20)
            .padding(.bottom, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 25) {
                    
                    // --- SEKTION: HEUTE ---
                    VStack(alignment: .leading, spacing: 15) {
                        HStack {
                            Text("HEUTE")
                                .font(.caption).bold()
                                .foregroundColor(.gray)
                                .tracking(1.2)
                            Spacer()
                            Text("3 NEU")
                                .font(.caption2).bold()
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(activeColor.opacity(0.2))
                                .foregroundColor(activeColor)
                                .clipShape(Capsule())
                        }
                        .padding(.horizontal)
                        
                        VStack(spacing: 12) {
                            NotificationRow(
                                icon: "paperplane.fill",
                                iconColor: .orange,
                                title: "Du wurdest in ein Geschäft eingeladen!",
                                message: "Café Central möchte dich als Mitarbeiter haben!",
                                time: "JETZT",
                                isNew: true
                            )
                            
                            NotificationRow(
                                icon: "star.circle.fill",
                                iconColor: .blue,
                                title: "Heute doppelte Stempel!",
                                message: "Sammle heute bei jedem Einkauf die doppelte Anzahl an...",
                                time: "1h",
                                isNew: true
                            )
                            
                            NotificationRow(
                                icon: "gift.fill",
                                iconColor: .green,
                                title: "Belohnung freigeschaltet",
                                message: "Glückwunsch! Du hast genug Stempel für einen gratis Kaffee...",
                                time: "2h",
                                isNew: true
                            )
                        }
                        .padding(.horizontal)
                    }
                    
                    // --- SEKTION: GESTERN ---
                    VStack(alignment: .leading, spacing: 15) {
                        Text("GESTERN")
                            .font(.caption).bold()
                            .foregroundColor(.gray)
                            .tracking(1.2)
                            .padding(.horizontal)
                        
                        VStack(spacing: 12) {
                            NotificationRow(
                                icon: "person.fill",
                                iconColor: .gray,
                                title: "Dein Profil ist fast fertig",
                                message: "Vervollständige dein Profil, um personalisierte Angebote zu erhalten.",
                                time: "GESTERN",
                                isNew: false
                            )
                        }
                        .padding(.horizontal)
                    }
                    
                    // Platzhalter für TabBar
                    Color.clear.frame(height: 120)
                }
                .padding(.top, 10)
            }
        }
        .background(Color(.systemGray6).opacity(0.5))
    }
}

// MARK: - Sub-View für eine einzelne Zeile
struct NotificationRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let message: String
    let time: String
    let isNew: Bool
    
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)

    var body: some View {
        HStack(alignment: .top, spacing: 15) {
            // Icon Badge
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 48, height: 48)
                
                Image(systemName: icon)
                    .foregroundColor(iconColor)
                    .font(.system(size: 20))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.black)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text(time)
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
                
                Text(message)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            // Punkt für neue Nachrichten
            if isNew {
                Circle()
                    .fill(activeColor)
                    .frame(width: 8, height: 8)
                    .padding(.top, 5)
            }
        }
        .padding(15)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.02), radius: 10, x: 0, y: 5)
    }
}
