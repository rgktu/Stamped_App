import SwiftUI
import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

struct QRCodeView: View {
    @Environment(\.dismiss) private var dismiss
    
    @AppStorage("user_name") private var userName = "Max Mustermann"
    @AppStorage("user_email") private var userEmail = "max.mustermann@example.com"
    @AppStorage("customer_code") private var customerCode = ""
    
    @State private var copiedCode = false
    
    // Demo-Banner
    @State private var showStampBanner = false
    @State private var didScheduleDemoBanner = false
    
    private let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var demoShopName: String {
        "Bäckerei Schmidt"
    }
    
    private var qrPayload: String {
        "DIGITALSTAMPS-CUSTOMER-\(customerCode)"
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            mainContent
            
            if showStampBanner {
                InAppStampNotificationBanner(shopName: demoShopName)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .transition(
                        .move(edge: .top)
                        .combined(with: .opacity)
                    )
                    .zIndex(999)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .onAppear {
            ensureCustomerCodeExists()
            startDemoStampBanner()
        }
        .alert("Kopiert", isPresented: $copiedCode) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Deine Kunden-ID wurde kopiert.")
        }
    }
    
    // MARK: - Main Content
    
    private var mainContent: some View {
        VStack(spacing: 0) {
            dragIndicator
            
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 26) {
                    introSection
                    
                    qrCard
                    
                    customerInfoCard
                    
                    infoBox
                    
                    copyButton
                    
                    
                    Color.clear.frame(height: 40)
                }
                .padding(.horizontal, 24)
                .padding(.top, 18)
            }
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
                
                if let qrImage = QRCodeGenerator.generateQRCode(from: qrPayload) {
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
                Text(userName)
                    .font(.system(size: 18, weight: .bold))
                    .lineLimit(1)
                
                Text(userEmail)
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
    
    // MARK: - Info Box
    
    private var infoBox: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "shield.checkered")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(brandColor)
            
            Text("Dein QR-Code enthält nur deine Kunden-ID. Persönliche Daten werden später über das Backend geschützt geladen.")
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
    
    // MARK: - Demo Info Box
    
    
    
    // MARK: - Copy Button
    
    private var copyButton: some View {
        Button(action: {
            UIPasteboard.general.string = customerCode
            copiedCode = true
        }) {
            HStack(spacing: 10) {
                Image(systemName: "doc.on.doc.fill")
                Text("Kunden-ID kopieren")
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(brandColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(brandColor.opacity(0.18), lineWidth: 1)
            )
            .cornerRadius(18)
        }
    }
    
    // MARK: - Demo Animation
    
    private func startDemoStampBanner() {
        guard !didScheduleDemoBanner else { return }
        didScheduleDemoBanner = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            let feedback = UINotificationFeedbackGenerator()
            feedback.notificationOccurred(.success)
            
            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                showStampBanner = true
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.90)) {
                    showStampBanner = false
                }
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
        
        return customerCode
    }
    
    private func ensureCustomerCodeExists() {
        let cleanCode = customerCode.filter { $0.isNumber }
        
        if cleanCode.count >= 6 {
            customerCode = cleanCode
            return
        }
        
        customerCode = Self.generateCustomerCode()
    }
    
    private static func generateCustomerCode() -> String {
        String(Int.random(in: 10_000_000...99_999_999))
    }
}

// MARK: - In-App Demo Notification Banner

struct InAppStampNotificationBanner: View {
    let shopName: String
    
    private let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(alignment: .top, spacing: 13) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.16))
                    .frame(width: 46, height: 46)
                
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.green)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("Stamped")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.gray)
                    
                    Text("gerade eben")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.gray.opacity(0.75))
                }
                
                Text("Du hast einen Stempel erhalten")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.primary)
                
                Text("Du hast einen Stempel bei \(shopName) erhalten.")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            Spacer()
        }
        .padding(15)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.55), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.18), radius: 18, x: 0, y: 8)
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
