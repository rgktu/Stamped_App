//
//  BusinessAIView.swift
//  Stamped_App
//
//  Created by Göktu Sen on 25.05.26.
//

import SwiftUI

struct AIContentSuggestion: Identifiable {

    let id = UUID()

    let title: String
    let message: String
}

struct BusinessAIView: View {

    let title: String
    let accentColor: Color
    let onSelect: (AIContentSuggestion) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var idea = ""
    @State private var tone = "Modern"

    @State private var suggestions: [AIContentSuggestion] = []

    @State private var isGenerating = false

    private let tones = [
        "Modern",
        "Luxus",
        "Freundlich",
        "Jung",
        "Premium",
        "Energiegeladen"
    ]

    var body: some View {

        NavigationStack {

            VStack(spacing: 0) {

                ScrollView {

                    VStack(spacing: 24) {

                        headerCard

                        ideaSection

                        toneSection

                        generateButton

                        if !suggestions.isEmpty {

                            suggestionsSection
                        }
                    }
                    .padding(20)
                }
            }
            .background(Color(.systemGray6))
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var headerCard: some View {

        VStack(alignment: .leading, spacing: 10) {

            HStack {

                Image(systemName: "sparkles")
                    .font(.system(size: 26))
                    .foregroundColor(accentColor)

                Spacer()
            }

            Text("KI Marketing Assistent")
                .font(.system(size: 25, weight: .bold))

            Text("Erstelle professionelle Texte mit Emojis, modernen Formulierungen und Marketing-Stil.")
                .font(.system(size: 15))
                .foregroundColor(.secondary)
                .lineSpacing(3)
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(24)
    }

    private var ideaSection: some View {

        VStack(alignment: .leading, spacing: 10) {

            Text("Worum geht es?")
                .font(.system(size: 17, weight: .bold))

            TextField(
                "z. B. Sommeraktion, Gratis Kaffee oder Geburtstagsaktion",
                text: $idea
            )
            .padding()
            .background(Color.white)
            .cornerRadius(16)
        }
    }

    private var toneSection: some View {

        VStack(alignment: .leading, spacing: 10) {

            Text("Tonart")
                .font(.system(size: 17, weight: .bold))

            ScrollView(.horizontal, showsIndicators: false) {

                HStack(spacing: 10) {

                    ForEach(tones, id: \.self) { item in

                        Button {

                            tone = item

                        } label: {

                            Text(item)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(
                                    tone == item ? .white : .primary
                                )
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .background(
                                    tone == item
                                    ? accentColor
                                    : Color.white
                                )
                                .cornerRadius(14)
                        }
                    }
                }
            }
        }
    }

    private var generateButton: some View {

        Button {

            generateSuggestions()

        } label: {

            HStack {

                if isGenerating {

                    ProgressView()
                        .tint(.white)

                } else {

                    Image(systemName: "sparkles")
                }

                Text("KI-Vorschläge generieren")
            }
            .font(.system(size: 17, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(accentColor)
            .cornerRadius(18)
        }
    }

    private var suggestionsSection: some View {

        VStack(alignment: .leading, spacing: 14) {

            HStack {

                Text("Vorschläge")
                    .font(.system(size: 21, weight: .bold))

                Spacer()

                Button {

                    generateSuggestions()

                } label: {

                    HStack(spacing: 6) {

                        Image(systemName: "arrow.clockwise")

                        Text("Weitere")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(accentColor)
                }
            }

            ForEach(suggestions) { suggestion in

                Button {

                    onSelect(suggestion)
                    dismiss()

                } label: {

                    VStack(alignment: .leading, spacing: 12) {

                        Text(suggestion.title)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.primary)

                        Text(suggestion.message)
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.leading)

                        HStack {

                            Spacer()

                            Text("Tippen zum Übernehmen")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(accentColor)
                        }
                    }
                    .padding(18)
                    .background(Color.white)
                    .cornerRadius(22)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func generateSuggestions() {

        isGenerating = true

        let topic =
        idea.isEmpty
        ? "Spezialangebot"
        : idea

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {

            suggestions = [

                AIContentSuggestion(
                    title:
                        "🔥 \(topic) nur heute sichern!",
                    message:
                        "Hey {name} 👋 Heute wartet unser \(topic.lowercased()) auf dich. Komm vorbei und profitiere von exklusiven Vorteilen ✨"
                ),

                AIContentSuggestion(
                    title:
                        "🎉 Exklusives \(topic)",
                    message:
                        "Nur für kurze Zeit 🚀 Sichere dir jetzt unser \(topic.lowercased()) und genieße besondere Extras bei deinem nächsten Besuch 😍"
                ),

                AIContentSuggestion(
                    title:
                        "☕ Zeit für etwas Besonderes",
                    message:
                        "Hallo {name} 💛 Wir haben etwas Neues für dich vorbereitet: unser \(topic.lowercased()) wartet bereits auf dich 🎁"
                )
            ]

            isGenerating = false
        }
    }
}
