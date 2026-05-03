import SwiftUI
import PhotosUI

struct DocumentUploadView: View {
    @Binding var currentStep: Int
    @Binding var selectedFileName: String?
    
    @State private var showFilePicker = false
    let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 25) {
            ProgressView(value: 0.8)
                .accentColor(brandBrown)
                .scaleEffect(x: 1, y: 2, anchor: .center)
                .padding(.top, 10)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Dokumente hochladen")
                    .font(.system(size: 32, weight: .bold))
                
                Text("Laden Sie Ihre Gewerbeanmeldung oder Arbeitserlaubnis hoch, um Ihr Geschäft zu verifizieren.")
                    .foregroundColor(.gray)
                    .font(.body)
            }
            
            VStack(spacing: 20) {
                VStack(spacing: 15) {
                    ZStack {
                        Circle()
                            .fill(brandBrown.opacity(0.1))
                            .frame(width: 80, height: 80)
                        
                        Image(systemName: "doc.badge.arrow.up")
                            .font(.system(size: 30))
                            .foregroundColor(brandBrown)
                    }
                    
                    Text(selectedFileName ?? "Noch kein Dokument ausgewählt")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                    
                    Text("PDF, JPG oder PNG (max. 10MB)")
                        .font(.caption)
                        .foregroundColor(.gray)
                    
                    Button(action: {
                        showFilePicker = true
                    }) {
                        HStack {
                            Image(systemName: "plus.circle")
                            Text("Dokument auswählen")
                        }
                        .fontWeight(.semibold)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(brandBrown, lineWidth: 1)
                        )
                        .foregroundColor(brandBrown)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8]))
                        .foregroundColor(.gray.opacity(0.3))
                )
            }
            .padding()
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: Color.black.opacity(0.05), radius: 10)
            
            HStack(alignment: .top, spacing: 15) {
                Image(systemName: "shield.lefthalf.filled")
                    .foregroundColor(.gray)
                
                Text("Ihre Daten werden sicher und verschlüsselt verarbeitet. Wir nutzen diese Dokumente ausschließlich zur Verifizierung Ihres Kontos.")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .lineSpacing(4)
            }
            .padding()
            .background(Color.gray.opacity(0.05))
            .cornerRadius(12)
            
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
                .background(selectedFileName != nil ? brandBrown : Color.gray.opacity(0.5))
                .cornerRadius(40)
            }
            .disabled(selectedFileName == nil)
        }
        .padding(.horizontal, 25)
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.pdf, .image],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    selectedFileName = url.lastPathComponent
                }
            case .failure(let error):
                print("Fehler beim Upload: \(error.localizedDescription)")
            }
        }
    }
}
