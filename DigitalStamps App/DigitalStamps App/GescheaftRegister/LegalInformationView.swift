import SwiftUI

struct LegalInformationView: View {
    @Binding var currentStep: Int
    @Binding var legalForm: String
    @Binding var vatId: String
    @Binding var taxNumber: String
    
    @State private var isConfirmed = false
    
    let legalForms = ["Einzelunternehmen", "GmbH", "UG (haftungsbeschränkt)", "GbR", "OHG", "KG", "e.K."]
    let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 25) {
            ProgressView(value: 0.6)
                .accentColor(brandBrown)
                .scaleEffect(x: 1, y: 2, anchor: .center)
                .padding(.top, 10)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Rechtliche Informationen")
                    .font(.system(size: 32, weight: .bold))
                
                Text("Diese Angaben sind für die Rechnungsstellung und Verifizierung zwingend erforderlich.")
                    .foregroundColor(.gray)
                    .font(.body)
            }
            
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Rechtsform")
                        .font(.caption.bold())
                    
                    Menu {
                        ForEach(legalForms, id: \.self) { form in
                            Button(form) { legalForm = form }
                        }
                    } label: {
                        HStack {
                            Text(legalForm.isEmpty ? "Wählen Sie Ihre Rechtsform" : legalForm)
                                .foregroundColor(legalForm.isEmpty ? .gray : .black)
                            Spacer()
                            Image(systemName: "chevron.down")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2)))
                    }
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Umsatzsteuer-Identifikationsnummer (USt-IdNr.)").font(.caption.bold())
                        Spacer()
                        Image(systemName: "info.circle").foregroundColor(.gray.opacity(0.5))
                    }
                    TextField("DE123456789", text: $vatId)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2)))
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Steuernummer").font(.caption.bold())
                        Spacer()
                        Image(systemName: "info.circle").foregroundColor(.gray.opacity(0.5))
                    }
                    TextField("12/345/67890", text: $taxNumber)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2)))
                }
                
                HStack(alignment: .top, spacing: 12) {
                    Button(action: { isConfirmed.toggle() }) {
                        Image(systemName: isConfirmed ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .foregroundColor(isConfirmed ? brandBrown : .gray.opacity(0.3))
                    }
                    
                    Text("Ich bestätige, dass die steuerlichen Angaben korrekt sind und der Wahrheit entsprechen.")
                        .font(.footnote)
                        .foregroundColor(.gray)
                        .lineSpacing(2)
                }
                .padding(.top, 10)
            }
            .padding()
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: Color.black.opacity(0.05), radius: 10)
            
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
                .background(isConfirmed ? brandBrown : Color.gray.opacity(0.5))
                .cornerRadius(40)
            }
            .disabled(!isConfirmed)
            
            HStack {
                Spacer()
                Text("Haben Sie Fragen?")
                    .foregroundColor(.gray)
                Button("Kontaktieren Sie unseren Support.") {}
                    .foregroundColor(.gray)
                    .underline()
                Spacer()
            }
            .font(.caption2)
            .padding(.bottom, 10)
        }
        .padding(.horizontal, 25)
    }
}
