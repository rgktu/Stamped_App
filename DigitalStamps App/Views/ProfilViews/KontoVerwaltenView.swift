import SwiftUI
import PhotosUI

struct KontoVerwaltenView: View {
    @Environment(\.dismiss) var dismiss
    
    // Verknüpfung zum selben Speicher wie in der ProfilView
    @AppStorage("user_name") private var name = "Max Mustermann"
    @AppStorage("user_email") private var email = "max.mustermann@example.com"
    
    // Für die Bildauswahl
    @State private var avatarItem: PhotosPickerItem?
    @State private var avatarImage: Image?
    
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)

    var body: some View {
        VStack(spacing: 0) {
            // --- HEADER ---
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .bold()
                        .foregroundColor(.black)
                }
                Spacer()
                Text("Konto verwalten")
                    .font(.headline)
                Spacer()
                Button("Speichern") {
                    dismiss()
                }
                .bold()
                .foregroundColor(activeColor)
            }
            .padding()
            .background(Color.white)

            ScrollView {
                VStack(spacing: 30) {
                    
                    // --- FOTO AUSWAHL ---
                    PhotosPicker(selection: $avatarItem, matching: .images) {
                        VStack {
                            if let avatarImage {
                                avatarImage
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 120, height: 120)
                                    .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(activeColor.opacity(0.1))
                                    .frame(width: 120, height: 120)
                                    .overlay(
                                        Image(systemName: "camera.fill")
                                            .foregroundColor(activeColor)
                                            .font(.title)
                                    )
                            }
                            Text("Profilbild anpassen")
                                .font(.subheadline)
                                .bold()
                                .foregroundColor(activeColor)
                                .padding(.top, 5)
                        }
                    }
                    .padding(.top, 20)
                    .onChange(of: avatarItem) { oldValue, newValue in // Hier sind jetzt zwei Parameter
                        Task {
                            if let data = try? await newValue?.loadTransferable(type: Data.self), // Nutze newValue
                               let uiImage = UIImage(data: data) {
                                avatarImage = Image(uiImage: uiImage)
                            }
                        }
                    }

                    // --- EINGABEFELDER ---
                    VStack(alignment: .leading, spacing: 8) {
                        Text("PERSÖNLICHE DETAILS")
                            .font(.caption2)
                            .foregroundColor(.gray)
                            .padding(.leading)
                        
                        VStack(spacing: 0) {
                            // Hier nutzen wir jetzt KontoEditField statt InputField
                            KontoEditField(label: "Name", text: $name)
                            Divider().padding(.leading)
                            KontoEditField(label: "E-Mail", text: $email)
                        }
                        .background(Color.white)
                        .cornerRadius(15)
                    }
                    .padding(.horizontal)
                }
            }
        }
        .background(Color(.systemGray6).opacity(0.5))
        .navigationBarHidden(true)
    }
}

// MARK: - EIGENE HILFS-VIEW (Umbenannt zur Vermeidung von Fehlern)
struct KontoEditField: View {
    let label: String
    @Binding var text: String
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.gray)
                .frame(width: 80, alignment: .leading)
            TextField("", text: $text)
                .textFieldStyle(PlainTextFieldStyle())
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
        }
        .padding()
    }
}
struct KontoVerwaltenView_Previews: PreviewProvider {
    static var previews: some View {
        KontoVerwaltenView()
    }
}

