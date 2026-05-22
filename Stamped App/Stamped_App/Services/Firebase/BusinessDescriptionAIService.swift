import Foundation
import FirebaseAILogic

final class BusinessDescriptionAIService {
    
    func generateBusinessDescription(
        businessName: String,
        category: String,
        address: String,
        currentDescription: String
    ) async throws -> String {
        
        let cleanBusinessName = businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCurrentDescription = currentDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanBusinessName.isEmpty else {
            throw BusinessDescriptionAIError.missingBusinessName
        }
        
        let prompt = """
        Du bist ein professioneller deutscher Copywriter für eine Stempel- und Loyalty-App.

        Aufgabe:
        Schreibe eine kurze Beschreibung für ein Geschäft.

        Regeln:
        - Schreibe auf Deutsch.
        - Maximal 2 bis 3 kurze Sätze.
        - Natürlich, freundlich und modern.
        - Keine Emojis.
        - Keine Hashtags.
        - Keine erfundenen Fakten.
        - Keine Öffnungszeiten erfinden.
        - Keine Bewertungen erfinden.
        - Keine Preise erfinden.
        - Nicht übertreiben.
        - Nur den fertigen Beschreibungstext ausgeben, keine Erklärung.

        Geschäftsdaten:
        Name: \(cleanBusinessName)
        Kategorie: \(cleanCategory.isEmpty ? "Nicht angegeben" : cleanCategory)
        Adresse: \(cleanAddress.isEmpty ? "Nicht angegeben" : cleanAddress)
        Bisherige Beschreibung: \(cleanCurrentDescription.isEmpty ? "Nicht angegeben" : cleanCurrentDescription)
        """
        
        let model = FirebaseAI
            .firebaseAI(backend: .googleAI())
            .generativeModel(modelName: "gemini-2.0-flash")
        
        let response = try await model.generateContent(prompt)
        
        let generatedText = response.text?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !generatedText.isEmpty else {
            throw BusinessDescriptionAIError.emptyResponse
        }
        
        return generatedText
    }
}

enum BusinessDescriptionAIError: LocalizedError {
    case missingBusinessName
    case emptyResponse
    
    var errorDescription: String? {
        switch self {
        case .missingBusinessName:
            return "Bitte gib zuerst den Namen deines Geschäfts ein."
        case .emptyResponse:
            return "Die KI konnte keine Beschreibung erstellen. Bitte versuche es erneut."
        }
    }
}
