import SwiftUI

struct BusinessDetailsView: View {
    @Binding var currentStep: Int
    @Binding var businessName: String
    @Binding var category: String
    @Binding var address: String
    
    @State private var showAlert = false
    
    private let categories = [
        "Café",
        "Bäckerei",
        "Restaurant",
        "Bar",
        "Snack/Imbiss"
    ]
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var canContinue: Bool {
        !businessName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 25) {
            ProgressView(value: 0.2)
                .accentColor(brandBrown)
                .scaleEffect(x: 1, y: 2, anchor: .center)
                .padding(.top, 10)

            VStack(alignment: .leading, spacing: 8) {
                Text("Erzählen Sie uns von Ihrem Geschäft")
                    .font(.system(size: 32, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)
                
                Text("Dies hilft uns, Ihr Profil optimal auf Ihre Bedürfnisse und Ihr Handwerk abzustimmen.")
                    .foregroundColor(.gray)
                    .font(.body)
            }
            
            VStack(spacing: 20) {
                CustomInputField(
                    label: "NAME DES GESCHÄFTS",
                    icon: "storefront",
                    placeholder: "z.B. L'Osteria",
                    text: $businessName
                )
                
                BusinessCategoryMenuField(
                    label: "KATEGORIE",
                    icon: "tent",
                    placeholder: "Wählen Sie eine Kategorie",
                    selection: $category,
                    options: categories
                )
                
                CustomInputField(
                    label: "GESCHÄFTSADRESSE",
                    icon: "location",
                    placeholder: "Straße, Hausnummer, PLZ und Stadt",
                    text: $address,
                    isLarge: true
                )
            }
            .padding()
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: Color.black.opacity(0.05), radius: 10)

            Button(action: {
                showAlert = true
            }) {
                HStack {
                    Image(systemName: "questionmark.circle")
                    Text("Warum benötigen wir diese Informationen?")
                }
                .font(.footnote)
                .foregroundColor(brandBrown)
            }
            .frame(maxWidth: .infinity)
            .alert(isPresented: $showAlert) {
                Alert(
                    title: Text("Datennutzung"),
                    message: Text("Diese Angaben werden genutzt, damit Kunden Sie in der App finden können. Die Adresse wird zudem für die Erstellung Ihrer digitalen Stempelkarten und Profileinstellungen benötigt."),
                    dismissButton: .default(Text("Verstanden"))
                )
            }

            Spacer()
            
            Button(action: {
                withAnimation {
                    currentStep += 1
                }
            }) {
                HStack {
                    Text("Weiter")
                    Image(systemName: "arrow.right")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(canContinue ? brandBrown : Color.gray.opacity(0.35))
                .cornerRadius(40)
            }
            .disabled(!canContinue)
        }
        .padding(.horizontal, 25)
    }
}

// MARK: - Kategorie Menu Field

struct BusinessCategoryMenuField: View {
    let label: String
    let icon: String
    let placeholder: String
    @Binding var selection: String
    let options: [String]
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var displayText: String {
        selection.isEmpty ? placeholder : selection
    }
    
    private var displayColor: Color {
        selection.isEmpty ? Color.gray.opacity(0.55) : Color.primary
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                Text(label)
                    .font(.caption.bold())
            }
            .foregroundColor(brandBrown)
            
            Menu {
                ForEach(options, id: \.self) { option in
                    Button(option) {
                        selection = option
                    }
                }
                
                if !selection.isEmpty {
                    Button(role: .destructive) {
                        selection = ""
                    } label: {
                        Text("Auswahl entfernen")
                    }
                }
            } label: {
                HStack {
                    Text(displayText)
                        .font(.system(size: 16))
                        .foregroundColor(displayColor)
                        .multilineTextAlignment(.leading)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color.gray.opacity(0.65))
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .tint(Color.primary)
        }
    }
}

// MARK: - Custom Input Field

struct CustomInputField: View {
    let label: String
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isLarge: Bool = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                Text(label)
                    .font(.caption.bold())
            }
            .foregroundColor(brandBrown)
            
            if isLarge {
                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text(placeholder)
                            .font(.system(size: 16))
                            .foregroundColor(Color.gray.opacity(0.45))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 16)
                    }
                    
                    TextEditor(text: $text)
                        .font(.system(size: 16))
                        .frame(height: 80)
                        .padding(10)
                        .scrollContentBackground(.hidden)
                        .background(Color.clear)
                }
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                )
            } else {
                TextField(placeholder, text: $text)
                    .font(.system(size: 16))
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .padding()
                    .background(Color.white)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )
            }
        }
    }
}
