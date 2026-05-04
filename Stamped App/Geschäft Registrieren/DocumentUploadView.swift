import SwiftUI
import PhotosUI
import UniformTypeIdentifiers // Wichtig für PDF/Dateitypen

struct DocumentUploadView: View {
    @Environment(\.dismiss) var dismiss
    
    // States für die Auswahl
    @State private var selectedItem: PhotosPickerItem? = nil
    @State private var showPhotoPicker = false
    @State private var showFileImporter = false
    @State private var showSelectionMenu = false
    
    @State private var fileName: String = "Noch kein Dokument ausgewählt"
    @State private var isFileSelected = false
    
    let brandBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    let backgroundColor = Color(red: 0.98, green: 0.97, blue: 0.95)
    
    var body: some View {
        ZStack {
            backgroundColor.ignoresSafeArea()
            
            VStack(spacing: 25) {
                // MARK: - Header & Progress (unverändert)
                headerSection
                
                // MARK: - Title
                titleSection
                
                // MARK: - Upload Area
                VStack(spacing: 20) {
                    VStack(spacing: 15) {
                        ZStack {
                            Circle()
                                .fill(brandBrown.opacity(0.1))
                                .frame(width: 60, height: 60)
                            
                            Image(systemName: isFileSelected ? "doc.fill" : "doc.badge.plus")
                                .font(.system(size: 24))
                                .foregroundColor(brandBrown)
                        }
                        
                        VStack(spacing: 4) {
                            Text(fileName)
                                .font(.system(size: 16, weight: .semibold))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                            
                            Text("PDF, JPG oder PNG (max. 10MB)")
                                .font(.system(size: 12))
                                .foregroundColor(.gray)
                        }
                        
                        // Button öffnet nun ein Auswahlmenü
                        Button(action: { showSelectionMenu = true }) {
                            HStack {
                                Image(systemName: "plus.circle")
                                Text(isFileSelected ? "Anderes Dokument" : "Dokument auswählen")
                            }
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(brandBrown)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(brandBrown, lineWidth: 1.5)
                            )
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [5]))
                            .foregroundColor(.gray.opacity(0.4))
                    )
                }
                .padding(.horizontal, 20)
                
                // MARK: - Security Note
                securityNote
                
                Spacer()
                
                // MARK: - Footer Button
                footerSection
            }
        }
        // MARK: - Picker & Sheets Logik
        
        // 1. Das Auswahlmenü (Foto oder Datei)
        .confirmationDialog("Wählen Sie eine Quelle", isPresented: $showSelectionMenu, titleVisibility: .visible) {
            Button("Foto Mediathek") { showPhotoPicker = true }
            Button("Datei auswählen (PDF, etc.)") { showFileImporter = true }
            Button("Abbrechen", role: .cancel) { }
        }
        
        // 2. Der Foto-Picker
        .photosPicker(isPresented: $showPhotoPicker, selection: $selectedItem, matching: .images)
        // Fix für die Deprecation: Wir nutzen die neue Syntax mit zwei Parametern (oldValue, newValue)
        .onChange(of: selectedItem) { oldValue, newValue in
            // Fix für 'Value never used': Wir prüfen direkt den newValue
            if newValue != nil {
                fileName = "Foto ausgewählt"
                isFileSelected = true
            }
        }
        
        // 3. Der Datei-Picker (iCloud, Downloads, etc.)
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.pdf, .image, .jpeg, .png],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    fileName = url.lastPathComponent
                    isFileSelected = true
                }
            case .failure(let error):
                print("Fehler beim Laden: \(error.localizedDescription)")
            }
        }
        .navigationBarHidden(true)
    }
    
    // Hilfs-Views für saubereren Code
    var headerSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "arrow.left").font(.system(size: 18, weight: .bold)).foregroundColor(.black)
                }
                Spacer()
                Text("Schritt 03 von 05").font(.system(size: 14, weight: .medium)).foregroundColor(.gray)
            }
            
            // Ersetze deine ProgressBar-Sektion durch diesen Code:
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.1))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(brandBrown)
                        // Nutze geo.size.width anstatt UIScreen.main
                        .frame(width: geo.size.width * 0.5, height: 8)
                }
            }
            .frame(height: 8)
            
        }.padding(.horizontal, 20).padding(.top, 10)
    }
    
    var titleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Dokumente hochladen").font(.system(size: 28, weight: .bold, design: .rounded))
            Text("Laden Sie Ihre Gewerbeanmeldung oder Arbeitserlaubnis hoch, um Ihr Geschäft zu verifizieren.")
                .font(.system(size: 15)).foregroundColor(.gray)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20)
    }
    
    var securityNote: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lock.shield").foregroundColor(.gray)
            Text("Ihre Daten werden sicher und verschlüsselt verarbeitet. Wir nutzen diese Dokumente ausschließlich zur Verifizierung Ihres Kontos.")
                .font(.system(size: 12)).foregroundColor(.gray.opacity(0.8))
        }.padding(15).background(Color.white).cornerRadius(12).padding(.horizontal, 20)
    }
    
    var footerSection: some View {
        VStack(spacing: 15) {
            Button(action: { /* Weiter */ }) {
                HStack { Text("Weiter"); Image(systemName: "arrow.right") }
                    .font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).frame(height: 55)
                    .background(isFileSelected ? brandBrown : Color.gray.opacity(0.5)) // Deaktiviert-Optik wenn nichts gewählt
                    .cornerRadius(15)
            }
            .disabled(!isFileSelected)
            Text("DIGITALSTAMPS").font(.system(size: 12, weight: .bold)).tracking(2).foregroundColor(.gray.opacity(0.5))
        }.padding(.horizontal, 20).padding(.bottom, 20)
    }
}

struct DocumentUploadView_Previews: PreviewProvider {
    static var previews: some View {
        DocumentUploadView()
    }
}
