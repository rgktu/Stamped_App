import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct DocumentUploadView: View {
    @Binding var currentStep: Int
    @Binding var selectedFileName: String?
    @Binding var selectedDocumentData: Data?
    @Binding var selectedDocumentContentType: String?
    
    @State private var showFilePicker = false
    @State private var fileErrorMessage: String? = nil
    
    private let maxFileSizeInBytes = 10 * 1024 * 1024
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var hasSelectedDocument: Bool {
        selectedFileName != nil &&
        selectedDocumentData != nil &&
        selectedDocumentContentType != nil
    }
    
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
                            .fill(hasSelectedDocument ? Color.green.opacity(0.12) : brandBrown.opacity(0.1))
                            .frame(width: 80, height: 80)
                        
                        Image(systemName: hasSelectedDocument ? "checkmark.doc.fill" : "doc.badge.arrow.up")
                            .font(.system(size: 30))
                            .foregroundColor(hasSelectedDocument ? .green : brandBrown)
                    }
                    
                    Text(selectedFileName ?? "Noch kein Dokument ausgewählt")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                    
                    Text(fileSizeText)
                        .font(.caption)
                        .foregroundColor(.gray)
                    
                    if let fileErrorMessage {
                        Text(fileErrorMessage)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                    }
                    
                    HStack(spacing: 12) {
                        Button(action: {
                            showFilePicker = true
                        }) {
                            HStack {
                                Image(systemName: hasSelectedDocument ? "arrow.triangle.2.circlepath" : "plus.circle")
                                Text(hasSelectedDocument ? "Dokument ändern" : "Dokument auswählen")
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
                        
                        if hasSelectedDocument {
                            Button(role: .destructive) {
                                clearSelectedDocument()
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.red)
                                    .frame(width: 42, height: 42)
                                    .background(Color.red.opacity(0.08))
                                    .cornerRadius(10)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .strokeBorder(
                            style: StrokeStyle(lineWidth: 2, dash: [8])
                        )
                        .foregroundColor(hasSelectedDocument ? Color.green.opacity(0.45) : Color.gray.opacity(0.3))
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
                .background(hasSelectedDocument ? brandBrown : Color.gray.opacity(0.5))
                .cornerRadius(40)
            }
            .disabled(!hasSelectedDocument)
        }
        .padding(.horizontal, 25)
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.pdf, .image],
            allowsMultipleSelection: false
        ) { result in
            handleFileImportResult(result)
        }
    }
    
    private var fileSizeText: String {
        guard let selectedDocumentData else {
            return "PDF, JPG oder PNG (max. 10MB)"
        }
        
        let mb = Double(selectedDocumentData.count) / 1024.0 / 1024.0
        return String(format: "Ausgewählt • %.2f MB", mb)
    }
    
    private func handleFileImportResult(_ result: Result<[URL], Error>) {
        fileErrorMessage = nil
        
        switch result {
        case .success(let urls):
            guard let url = urls.first else {
                fileErrorMessage = "Es wurde keine Datei ausgewählt."
                clearSelectedDocument()
                return
            }
            
            readSelectedFile(from: url)
            
        case .failure(let error):
            fileErrorMessage = "Fehler beim Auswählen: \(error.localizedDescription)"
            clearSelectedDocument()
        }
    }
    
    private func readSelectedFile(from url: URL) {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }
        
        do {
            let resourceValues = try url.resourceValues(forKeys: [.fileSizeKey, .contentTypeKey])
            let fileSize = resourceValues.fileSize ?? 0
            
            guard fileSize > 0 else {
                fileErrorMessage = "Die Datei ist leer oder konnte nicht gelesen werden."
                clearSelectedDocument()
                return
            }
            
            guard fileSize <= maxFileSizeInBytes else {
                fileErrorMessage = "Die Datei ist zu groß. Maximal erlaubt sind 10MB."
                clearSelectedDocument()
                return
            }
            
            let data = try Data(contentsOf: url)
            let fileName = url.lastPathComponent
            let contentType = detectContentType(url: url, fallbackType: resourceValues.contentType)
            
            selectedFileName = fileName
            selectedDocumentData = data
            selectedDocumentContentType = contentType
            fileErrorMessage = nil
            
        } catch {
            fileErrorMessage = "Die Datei konnte nicht gelesen werden: \(error.localizedDescription)"
            clearSelectedDocument()
        }
    }
    
    private func detectContentType(url: URL, fallbackType: UTType?) -> String {
        if let fallbackType {
            if fallbackType.conforms(to: .pdf) {
                return "application/pdf"
            }
            
            if fallbackType.conforms(to: .png) {
                return "image/png"
            }
            
            if fallbackType.conforms(to: .jpeg) {
                return "image/jpeg"
            }
            
            if fallbackType.conforms(to: .image) {
                return "image/jpeg"
            }
        }
        
        let ext = url.pathExtension.lowercased()
        
        switch ext {
        case "pdf":
            return "application/pdf"
        case "png":
            return "image/png"
        case "jpg", "jpeg":
            return "image/jpeg"
        default:
            return "application/octet-stream"
        }
    }
    
    private func clearSelectedDocument() {
        selectedFileName = nil
        selectedDocumentData = nil
        selectedDocumentContentType = nil
    }
}
