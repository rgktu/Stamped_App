import SwiftUI

struct QRCodeView: View {
    @Environment(\.dismiss) var dismiss
    let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 25) {
            Capsule()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 40, height: 5)
                .padding(.top, 10)
            
            Spacer()
            
            Text("Mein QR-Code")
                .font(.system(size: 24, weight: .bold))
            
            VStack(spacing: 30) {
                ZStack {
                    QRFrame()
                        .stroke(brandColor, lineWidth: 3)
                        .frame(width: 220, height: 220)
                    
                    Image(systemName: "qrcode")
                        .resizable()
                        .frame(width: 180, height: 180)
                }
                .padding(.top, 40)
                
                VStack(spacing: 8) {
                    Text("KUNDEN-ID")
                        .font(.caption).bold()
                        .foregroundColor(.secondary)
                        .kerning(1.2)
                    
                    Text("ID: 928374")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                }
                .padding(.bottom, 40)
            }
            .frame(maxWidth: .infinity)
            .background(Color.white)
            .cornerRadius(30)
            .shadow(color: Color.black.opacity(0.05), radius: 20)
            .padding(.horizontal, 30)
            
            Text("Im Geschäft beim Kauf vorzeigen, um Punkte zu sammeln und Rabatte zu aktivieren.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 50)
            
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 2).fill(brandColor).frame(width: 40, height: 4)
                RoundedRectangle(cornerRadius: 2).fill(Color.gray.opacity(0.2)).frame(width: 20, height: 4)
            }
            
            Spacer()
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }
}

struct QRFrame: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let size: CGFloat = 25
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
