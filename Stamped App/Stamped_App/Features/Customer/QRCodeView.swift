import SwiftUI
import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins
import FirebaseAuth
import FirebaseFirestore

struct QRCodeView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var customerCode = ""
    @State private var copiedCode = false
    @State private var isLoadingCode = false
    @State private var errorMessage: String? = nil
    
    private let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var displayName: String {
        let name = authVM.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "User" : name
    }
    
    private var displayEmail: String {
        let email = authVM.email.trimmingCharacters(in: .whitespacesAndNewlines)
        return email.isEmpty ? "Keine E-Mail hinterlegt" : email
    }
    
    private var qrPayload: String {
        "STAMPED-CUSTOMER-\(customerCode)"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            dragIndicator
            
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 26) {
                    introSection
                    
                    qrCard
                    
                    customerInfoCard
                    
                    if let errorMessage {
                        errorBox(errorMessage)
                    }
                    
                    infoBox
                    
                    copyButton
                    
                    Color.clear.frame(height: 40)
                }
                .padding(.horizontal, 24)
                .padding(.top, 18)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .onAppear {
            authVM.loadCurrentUserProfile()
            loadCustomerCodeFromFirestore()
        }
        .alert("Kopiert", isPresented: $copiedCode) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Deine Kunden-ID wurde kopiert.")
        }
    }
    
    // MARK: - Top
    
    private var dragIndicator: some View {
        Capsule()
            .fill(Color.gray.opacity(0.28))
            .frame(width: 42, height: 5)
            .padding(.top, 10)
            .padding(.bottom, 8)
    }
    
    private var header: some View {
        HStack {
            Button(action: {
                dismiss()
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.black)
                    .frame(width: 38, height: 38)
                    .background(Color.white)
                    .clipShape(Circle())
            }
            
            Spacer()
            
            Text("Mein QR-Code")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Color.clear.frame(width: 38, height: 38)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }
    
    // MARK: - Intro
    
    private var introSection: some View {
        VStack(spacing: 8) {
            Text("Beim Kauf vorzeigen")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
            
            Text("Der Mitarbeiter scannt diesen Code, damit deine Stempel automatisch deinem Konto hinzugefügt werden.")
                .font(.system(size: 15))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 8)
        }
    }
    
    // MARK: - QR Card
    
    private var qrCard: some View {
        VStack(spacing: 24) {
            ZStack {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 285, height: 285)
                    .shadow(color: Color.black.opacity(0.06), radius: 18, x: 0, y: 8)
                
                QRCornerFrame()
                    .stroke(brandColor, lineWidth: 4)
                    .frame(width: 245, height: 245)
                
                if isLoadingCode {
                    VStack(spacing: 12) {
                        ProgressView()
                            .tint(brandColor)
                        
                        Text("QR-Code wird geladen...")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                } else if customerCode.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "qrcode")
                            .font(.system(size: 70, weight: .semibold))
                            .foregroundColor(brandColor.opacity(0.55))
                        
                        Text("Kein Code verfügbar")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                } else if let qrImage = QRCodeGenerator.generateQRCode(from: qrPayload) {
                    Image(uiImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 205, height: 205)
                } else {
                    Image(systemName: "qrcode")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 180, height: 180)
                        .foregroundColor(brandColor)
                }
            }
            
            VStack(spacing: 7) {
                Text("KUNDEN-ID")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.secondary)
                    .tracking(1.4)
                
                Text(formattedCustomerCode)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .background(Color.white)
        .cornerRadius(32)
        .shadow(color: Color.black.opacity(0.045), radius: 18, x: 0, y: 10)
    }
    
    // MARK: - Customer Info
    
    private var customerInfoCard: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(brandColor.opacity(0.12))
                .frame(width: 58, height: 58)
                .overlay(
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 27, weight: .semibold))
                        .foregroundColor(brandColor)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(displayName)
                    .font(.system(size: 18, weight: .bold))
                    .lineLimit(1)
                
                Text(displayEmail)
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            
            Spacer()
        }
        .padding(18)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Error Box
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.red)
            
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.red)
                .lineSpacing(3)
            
            Spacer()
        }
        .padding(15)
        .background(Color.red.opacity(0.08))
        .cornerRadius(18)
    }
    
    // MARK: - Info Box
    
    private var infoBox: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "shield.checkered")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(brandColor)
            
            Text("Dein QR-Code enthält nur deine Kunden-ID. Persönliche Daten werden aus der Datenbank geschützt geladen.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .lineSpacing(3)
        }
        .padding(16)
        .background(brandColor.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(brandColor.opacity(0.14), lineWidth: 1)
        )
        .cornerRadius(18)
    }
    
    // MARK: - Copy Button
    
    private var copyButton: some View {
        Button(action: {
            guard !customerCode.isEmpty else { return }
            
            UIPasteboard.general.string = customerCode
            copiedCode = true
        }) {
            HStack(spacing: 10) {
                Image(systemName: "doc.on.doc.fill")
                Text("Kunden-ID kopieren")
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(customerCode.isEmpty ? .gray : brandColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(customerCode.isEmpty ? Color.gray.opacity(0.16) : brandColor.opacity(0.18), lineWidth: 1)
            )
            .cornerRadius(18)
        }
        .buttonStyle(.plain)
        .disabled(customerCode.isEmpty)
    }
    
    // MARK: - Firestore
    
    private func loadCustomerCodeFromFirestore() {
        errorMessage = nil
        
        guard let userId = Auth.auth().currentUser?.uid else {
            errorMessage = "Du bist aktuell nicht eingeloggt."
            return
        }
        
        isLoadingCode = true
        
        let db = Firestore.firestore()
        
        db.collection("users")
            .document(userId)
            .getDocument { snapshot, error in
                DispatchQueue.main.async {
                    if let error {
                        self.isLoadingCode = false
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    
                    let data = snapshot?.data()
                    let existingCode = (data?["customerCode"] as? String ?? "")
                        .filter { $0.isNumber }
                    
                    if existingCode.count >= 6 {
                        self.customerCode = existingCode
                        self.isLoadingCode = false
                        return
                    }
                    
                    self.createAndSaveCustomerCode(userId: userId)
                }
            }
    }
    
    private func createAndSaveCustomerCode(userId: String) {
        let newCode = Self.generateCustomerCode()
        let db = Firestore.firestore()
        
        db.collection("users")
            .document(userId)
            .setData([
                "customerCode": newCode,
                "updatedAt": Timestamp(date: Date())
            ], merge: true) { error in
                DispatchQueue.main.async {
                    self.isLoadingCode = false
                    
                    if let error {
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    
                    self.customerCode = newCode
                }
            }
    }
    
    // MARK: - Helpers
    
    private var formattedCustomerCode: String {
        let digits = customerCode.filter { $0.isNumber }
        
        if digits.count == 8 {
            let first = digits.prefix(4)
            let second = digits.suffix(4)
            return "\(first) \(second)"
        }
        
        if digits.isEmpty {
            return "---- ----"
        }
        
        return digits
    }
    
    private static func generateCustomerCode() -> String {
        String(Int.random(in: 10_000_000...99_999_999))
    }
}

// MARK: - QR Generator

enum QRCodeGenerator {
    static func generateQRCode(from string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        
        let data = Data(string.utf8)
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("Q", forKey: "inputCorrectionLevel")
        
        guard let outputImage = filter.outputImage else {
            return nil
        }
        
        let transform = CGAffineTransform(scaleX: 14, y: 14)
        let scaledImage = outputImage.transformed(by: transform)
        
        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else {
            return nil
        }
        
        return UIImage(cgImage: cgImage)
    }
}

// MARK: - QR Frame

struct QRCornerFrame: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let size: CGFloat = 28
        
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + size))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + size, y: rect.minY))
        
        path.move(to: CGPoint(x: rect.maxX - size, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + size))
        
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY - size))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + size, y: rect.maxY))
        
        path.move(to: CGPoint(x: rect.maxX - size, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - size))
        
        return path
    }
}
