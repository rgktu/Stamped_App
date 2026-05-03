import SwiftUI

struct BusinessDetailsView: View {
    @Binding var currentStep: Int
    @Binding var businessName: String
    @Binding var category: String
    @Binding var address: String
    
    @State private var showAlert = false
    
    let categories = ["Restaurant", "Imbiss", "Café", "Bar", "Bäckerei", "Pizzeria", "Eisdiele", "Bistro"]
    let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)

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
                CustomInputField(label: "NAME DES GESCHÄFTS", icon: "storefront", placeholder: "z.B. L'Osteria", text: $businessName)
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "tent")
                        Text("KATEGORIE").font(.caption.bold())
                    }.foregroundColor(brandBrown)
                    
                    Picker("Wählen Sie eine Kategorie", selection: $category) {
                        Text("Wählen Sie eine Kategorie").tag("")
                        ForEach(categories, id: \.self) { cat in
                            Text(cat).tag(cat)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color.white)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2)))
                }
                
                CustomInputField(label: "GESCHÄFTSADRESSE", icon: "location", placeholder: "Straße, Hausnummer, PLZ und Stadt", text: $address, isLarge: true)
            }
            .padding()
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: Color.black.opacity(0.05), radius: 10)

            Button(action: { showAlert = true }) {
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
                withAnimation { currentStep += 1 }
            }) {
                HStack {
                    Text("Weiter")
                    Image(systemName: "arrow.right")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(brandBrown)
                .cornerRadius(40)
            }
        }
        .padding(.horizontal, 25)
    }
}

struct CustomInputField: View {
    let label: String
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isLarge: Bool = false
    let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                Text(label).font(.caption.bold())
            }.foregroundColor(brandBrown)
            
            if isLarge {
                TextEditor(text: $text)
                    .frame(height: 80)
                    .padding(10)
                    .background(Color.white)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2)))
            } else {
                TextField(placeholder, text: $text)
                    .padding()
                    .background(Color.white)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2)))
            }
        }
    }
}
