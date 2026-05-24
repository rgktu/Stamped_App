import SwiftUI
import UIKit
import MapKit
import FirebaseAuth
import FirebaseFirestore

struct ShopDetailView: View {
    @Binding var shop: Shop
    var showFavoriteButton: Bool = true
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var shopStore: ShopStore
    
    @State private var remoteProgress: CustomerStampProgress? = nil
    @State private var progressError: String? = nil
    @State private var showRewardQR = false
    @State private var customerCode = ""
    @State private var isLoadingCustomerCode = false
    @State private var followersCount: Int = 0
    
    private let progressService = CustomerStampProgressService()
    private let brownColor = Color(red: 0.55, green: 0.35, blue: 0.25)
    
    private var followerText: String {
        followersCount == 1 ? "1 Follower" : "\(followersCount) Follower"
    }
    
    private var effectiveCurrentStamps: Int {
        remoteProgress?.currentStamps ?? shop.currentStamps
    }
    
    private var effectiveTotalStamps: Int {
        remoteProgress?.totalStamps ?? shop.totalStamps
    }
    
    private var effectiveRewardText: String {
        remoteProgress?.rewardText ?? shop.rewardText
    }
    
    private var effectiveRewardDescription: String {
        remoteProgress?.rewardDescription ?? shop.rewardDescription
    }
    
    private var effectiveAvailableRewards: Int {
        remoteProgress?.availableRewards ?? shop.availableRewards
    }
    
    private var stampsRemaining: Int {
        max(0, effectiveTotalStamps - effectiveCurrentStamps)
    }
    
    private var progressValue: Double {
        guard effectiveTotalStamps > 0 else { return 0 }
        return min(Double(effectiveCurrentStamps) / Double(effectiveTotalStamps), 1.0)
    }
    
    private var displayAddress: String {
        let remoteAddress = remoteProgress?.address.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let shopAddress = shop.address.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if !remoteAddress.isEmpty {
            return remoteAddress
        }
        
        if !shopAddress.isEmpty {
            return shopAddress
        }
        
        return "Adresse noch nicht hinterlegt"
    }
    
    private var displayDescription: String {
        shop.description.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private var canShowRewardQR: Bool {
        effectiveAvailableRewards > 0 &&
        !(shop.businessId?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
    }
    
    private var rewardPayload: String {
        let cleanBusinessId = shop.businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let cleanCustomerCode = customerCode.filter { $0.isNumber }
        return "STAMPED-REWARD|businessId=\(cleanBusinessId)|customerCode=\(cleanCustomerCode)"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    imageCard
                    
                    if !displayDescription.isEmpty {
                        descriptionBox
                    }
                    
                    if let progressError {
                        errorBox(progressError)
                    }
                    
                    progressHeadline
                    
                    progressBar
                    
                    designedStampCard
                    
                    rewardBox
                    
                    if canShowRewardQR {
                        rewardQRButton
                    }
                    
                    if shop.hasActiveOffers {
                        offersSection
                    }
                    
                    locationBox
                    
                    if shop.hasContactInfo {
                        contactBox
                    }
                    
                    Spacer(minLength: 90)
                }
                .padding(.top, 8)
            }
        }
        .navigationBarHidden(true)
        .background(Color.white.ignoresSafeArea())
        .onAppear {
            followersCount = shop.favoriteCount
            startProgressListener()
            loadCustomerCode()
            loadFollowersCount()
        }
        .onDisappear {
            progressService.stopListening()
        }
        .sheet(isPresented: $showRewardQR) {
            RewardQRCodeSheet(
                businessName: shop.name,
                rewardText: effectiveRewardText,
                availableRewards: effectiveAvailableRewards,
                rewardPayload: rewardPayload
            )
        }
    }
    
    private var contactBox: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(brownColor.opacity(0.12))
                        .frame(width: 42, height: 42)
                    
                    Image(systemName: "person.crop.circle.badge.questionmark")
                        .foregroundColor(brownColor)
                        .font(.system(size: 18, weight: .semibold))
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    Text("Kontakt")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text("Nimm direkt Kontakt mit dem Geschäft auf.")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            
            VStack(spacing: 10) {
                if !shop.phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    contactButton(
                        title: "Anrufen",
                        icon: "phone.fill",
                        action: openPhone
                    )
                }
                
                if !shop.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    contactButton(
                        title: "E-Mail schreiben",
                        icon: "envelope.fill",
                        action: openEmail
                    )
                }
                
                if !shop.websiteURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    contactButton(
                        title: "Website öffnen",
                        icon: "globe",
                        action: openWebsite
                    )
                }
                
                if !shop.instagramName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    contactButton(
                        title: "Instagram öffnen",
                        icon: "camera.fill",
                        action: openInstagram
                    )
                }
            }
        }
        .padding(16)
        .background(Color(.systemGray6).opacity(0.55))
        .cornerRadius(20)
        .padding(.horizontal)
    }
    
    private func contactButton(
        title: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .frame(width: 22)
                
                Text(title)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
            }
            .font(.system(size: 15, weight: .bold))
            .foregroundColor(brownColor)
            .padding(.vertical, 13)
            .padding(.horizontal, 14)
            .background(Color.white)
            .cornerRadius(14)
        }
        .buttonStyle(.plain)
    }
    
    private func openPhone() {
        let cleanPhone = shop.phoneNumber
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
        
        guard let url = URL(string: "tel://\(cleanPhone)") else { return }
        UIApplication.shared.open(url)
    }
    
    private func openEmail() {
        let cleanEmail = shop.email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: "mailto:\(cleanEmail)") else { return }
        UIApplication.shared.open(url)
    }
    
    private func openWebsite() {
        var cleanWebsite = shop.websiteURL.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if !cleanWebsite.lowercased().hasPrefix("http") {
            cleanWebsite = "https://\(cleanWebsite)"
        }
        
        guard let url = URL(string: cleanWebsite) else { return }
        UIApplication.shared.open(url)
    }
    
    private func openInstagram() {
        var cleanInstagram = shop.instagramName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        cleanInstagram = cleanInstagram
            .replacingOccurrences(of: "@", with: "")
            .replacingOccurrences(of: "https://instagram.com/", with: "")
            .replacingOccurrences(of: "https://www.instagram.com/", with: "")
        
        guard let url = URL(string: "https://instagram.com/\(cleanInstagram)") else { return }
        UIApplication.shared.open(url)
    }
    
    private func startProgressListener() {
        progressError = nil
        
        let cleanBusinessId = shop.businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            remoteProgress = nil
            return
        }
        
        progressService.listenToProgress(
            businessId: cleanBusinessId,
            onUpdate: { progress in
                DispatchQueue.main.async {
                    remoteProgress = progress
                    
                    guard let progress else { return }
                    
                    withAnimation(.spring()) {
                        shop.currentStamps = progress.currentStamps
                        shop.totalStamps = progress.totalStamps
                        shop.rewardText = progress.rewardText
                        shop.rewardDescription = progress.rewardDescription
                        shop.address = progress.address
                        shop.availableRewards = progress.availableRewards
                    }
                }
            },
            onError: { errorMessage in
                DispatchQueue.main.async {
                    progressError = errorMessage
                }
            }
        )
    }
    
    private func loadFollowersCount() {
        let cleanBusinessId = shop.businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            followersCount = shop.favoriteCount
            return
        }
        
        Firestore.firestore()
            .collection("businesses")
            .document(cleanBusinessId)
            .addSnapshotListener { snapshot, _ in
                DispatchQueue.main.async {
                    let data = snapshot?.data() ?? [:]
                    let favoriteCount = data["favoriteCount"] as? Int
                    let followerCount = data["followerCount"] as? Int
                    
                    followersCount = favoriteCount ?? followerCount ?? shop.favoriteCount
                    shop.favoriteCount = followersCount
                }
            }
    }
    
    private func loadCustomerCode() {
        guard let userId = Auth.auth().currentUser?.uid else {
            return
        }
        
        isLoadingCustomerCode = true
        
        Firestore.firestore()
            .collection("users")
            .document(userId)
            .getDocument { snapshot, _ in
                DispatchQueue.main.async {
                    isLoadingCustomerCode = false
                    
                    let code = (snapshot?.data()?["customerCode"] as? String ?? "")
                        .filter { $0.isNumber }
                    
                    customerCode = code
                }
            }
    }
    
    private var header: some View {
        ZStack {
            HStack {
                Button(action: {
                    dismiss()
                }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.black)
                }
                .buttonStyle(.plain)
                
                Spacer()
            }
            
            Text(shop.name)
                .font(.system(size: 17, weight: .bold))
                .lineLimit(1)
                .padding(.horizontal, 46)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(Color.white)
    }
    
    private var imageCard: some View {
        ZStack(alignment: .bottomLeading) {
            ShopImageFillView(
                shop: shop,
                placeholderSystemName: "storefront",
                showDarkOverlay: true
            )
            .frame(height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            
            if showFavoriteButton {
                VStack {
                    HStack {
                        Spacer()
                        
                        favoriteButton
                            .padding(14)
                    }
                    
                    Spacer()
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(shop.category.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(brownColor)
                        .foregroundColor(.white)
                        .cornerRadius(6)
                    
                    if shop.isNew {
                        Text("NEU")
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.90))
                            .foregroundColor(brownColor)
                            .cornerRadius(6)
                    }
                }
                
                Text(shop.subHeadline)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }
            .padding(20)
        }
        .padding(.horizontal)
    }
    
    private var favoriteButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            
            let newValue = !shop.isFavorite
            
            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                shop.isFavorite = newValue
                
                if newValue {
                    followersCount += 1
                } else {
                    followersCount = max(0, followersCount - 1)
                }
            }
            
            shopStore.setFavorite(
                shopID: shop.id,
                isFavorite: newValue
            )
        } label: {
            HStack(spacing: 8) {
                Image(systemName: shop.isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 13, weight: .bold))
                
                VStack(alignment: .leading, spacing: 0) {
                    Text(shop.isFavorite ? "Folge ich" : "Folgen")
                        .font(.system(size: 13, weight: .bold))
                    
                    Text("\(followersCount) Follower")
                        .font(.system(size: 10, weight: .medium))
                        .opacity(0.82)
                }
            }
            .foregroundColor(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 1.0, green: 0.32, blue: 0.55),
                        Color(red: 1.0, green: 0.18, blue: 0.45)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .cornerRadius(18)
            .shadow(
                color: Color.pink.opacity(0.22),
                radius: 10,
                x: 0,
                y: 5
            )
        }
        .buttonStyle(.plain)
    }
    
    private var descriptionBox: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(brownColor.opacity(0.12))
                        .frame(width: 38, height: 38)
                    
                    Image(systemName: "text.alignleft")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(brownColor)
                }
                
                Text("Über dieses Geschäft")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.primary)
                
                Spacer()
            }
            
            Text(displayDescription)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(Color(.systemGray6).opacity(0.55))
        .cornerRadius(20)
        .padding(.horizontal)
    }
    
    private var progressHeadline: some View {
        VStack(spacing: 6) {
            if effectiveAvailableRewards > 0 {
                Text("Belohnung freigeschaltet")
                    .font(.system(size: 24, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.primary)
            } else {
                Text("Noch \(stampsRemaining) Stempel bis\nzur Belohnung")
                    .font(.system(size: 24, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.primary)
            }
            
            Text(effectiveRewardDescription)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 30)
    }
    
    private var progressBar: some View {
        VStack(spacing: 7) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.systemGray5))
                        .frame(height: 9)
                    
                    Capsule()
                        .fill(brownColor)
                        .frame(width: max(effectiveCurrentStamps > 0 ? 9 : 0, geo.size.width * progressValue), height: 9)
                }
            }
            .frame(height: 9)
            
            HStack {
                Text("\(effectiveCurrentStamps) von \(effectiveTotalStamps) Stempeln")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(brownColor)
                
                Spacer()
                
                Text("\(Int(progressValue * 100))%")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(brownColor)
            }
        }
        .padding(.horizontal, 28)
    }
    
    private var designedStampCard: some View {
        CustomerDesignedStampCardView(
            shop: shop,
            currentStamps: effectiveCurrentStamps,
            totalStamps: effectiveTotalStamps,
            rewardText: effectiveRewardText
        )
        .padding(.horizontal)
    }
    
    private var rewardBox: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.12))
                    .frame(width: 40, height: 40)
                
                Image(systemName: "gift.fill")
                    .foregroundColor(.green)
                    .font(.system(size: 16))
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(effectiveAvailableRewards > 0 ? "\(effectiveAvailableRewards)x Belohnung verfügbar" : "Nächste Belohnung")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.primary)
                
                Text(effectiveRewardText)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(15)
        .background(Color.green.opacity(0.06))
        .cornerRadius(18)
        .padding(.horizontal)
    }
    
    private var rewardQRButton: some View {
        Button {
            guard !customerCode.isEmpty else {
                loadCustomerCode()
                return
            }
            
            showRewardQR = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "qrcode")
                Text("Gewinn-QR anzeigen")
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(brownColor)
            .cornerRadius(18)
        }
        .buttonStyle(.plain)
        .disabled(customerCode.isEmpty || isLoadingCustomerCode)
        .opacity(customerCode.isEmpty || isLoadingCustomerCode ? 0.55 : 1)
        .padding(.horizontal)
    }
    
    private var offersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Aktuelle Angebote")
                .font(.system(size: 20, weight: .bold))
            
            VStack(spacing: 10) {
                ForEach(shop.visibleOffers) { offer in
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(brownColor.opacity(0.12))
                                .frame(width: 40, height: 40)
                            
                            Image(systemName: "tag.fill")
                                .foregroundColor(brownColor)
                                .font(.system(size: 15, weight: .bold))
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(offer.title)
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.primary)
                                
                                Spacer()
                                
                                Text(offer.badgeText)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(brownColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(brownColor.opacity(0.10))
                                    .cornerRadius(10)
                            }
                            
                            Text(offer.description)
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                            
                            Text(offer.validUntilText)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(14)
                    .background(Color.white)
                    .cornerRadius(16)
                }
            }
        }
        .padding(16)
        .background(Color(.systemGray6).opacity(0.45))
        .cornerRadius(20)
        .padding(.horizontal)
    }
    
    private var locationBox: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(brownColor.opacity(0.12))
                        .frame(width: 42, height: 42)
                    
                    Image(systemName: "mappin.and.ellipse")
                        .foregroundColor(brownColor)
                        .font(.system(size: 18, weight: .semibold))
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    Text("Adresse")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text(displayAddress)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                Spacer()
            }
            
            Button(action: openInAppleMaps) {
                HStack(spacing: 10) {
                    Image(systemName: "map.fill")
                    Text("In Apple Maps öffnen")
                }
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(brownColor)
                .cornerRadius(16)
            }
            .buttonStyle(.plain)
            .disabled(displayAddress == "Adresse noch nicht hinterlegt")
            .opacity(displayAddress == "Adresse noch nicht hinterlegt" ? 0.45 : 1.0)
        }
        .padding(16)
        .background(Color(.systemGray6).opacity(0.55))
        .cornerRadius(20)
        .padding(.horizontal)
    }
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.red)
            
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.red)
                .lineSpacing(3)
            
            Spacer()
        }
        .padding(13)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
        .padding(.horizontal)
    }
    
    private func openInAppleMaps() {
        let cleanAddress = displayAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanAddress.isEmpty else { return }
        guard cleanAddress != "Adresse noch nicht hinterlegt" else { return }
        
        let encodedAddress = cleanAddress.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? cleanAddress
        let urlString = "http://maps.apple.com/?q=\(encodedAddress)"
        
        guard let url = URL(string: urlString) else { return }
        
        UIApplication.shared.open(url)
    }
}

// MARK: - Customer Designed Stamp Card

struct CustomerDesignedStampCardView: View {
    let shop: Shop
    let currentStamps: Int
    let totalStamps: Int
    let rewardText: String
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var stampCount: Int {
        max(1, min(totalStamps, 30))
    }
    
    private var filledCount: Int {
        max(0, min(currentStamps, stampCount))
    }
    
    private var stampColor: Color {
        Color(hex: shop.stampColorHex) ?? brandBrown
    }
    
    private var stampOpacity: Double {
        max(0.30, min(1.0, shop.inkDensity))
    }
    
    private var cardCornerRadius: CGFloat {
        18 + CGFloat(shop.roundness * 14)
    }
    
    private var stampSize: CGFloat {
        if stampCount <= 6 {
            return 48
        }
        
        if stampCount <= 12 {
            return 44
        }
        
        if stampCount <= 18 {
            return 36
        }
        
        return 30
    }
    
    private var columnCount: Int {
        if stampCount <= 6 {
            return 3
        }
        
        if stampCount <= 12 {
            return 5
        }
        
        return 6
    }
    
    private var gridColumns: [GridItem] {
        Array(
            repeating: GridItem(.fixed(stampSize), spacing: stampCount > 18 ? 8 : 12),
            count: columnCount
        )
    }
    
    var body: some View {
        ZStack {
            backgroundLayer
            
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(shop.name)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        
                        Text(rewardText)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white.opacity(0.85))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    
                    Spacer()
                    
                    Text("\(filledCount)/\(stampCount)")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(0.16))
                        .clipShape(Capsule())
                }
                
                LazyVGrid(columns: gridColumns, alignment: .leading, spacing: stampCount > 18 ? 8 : 12) {
                    ForEach(0..<stampCount, id: \.self) { index in
                        stampSlot(index: index)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(22)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 230)
        .clipShape(RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.08), radius: 16, x: 0, y: 8)
    }
    
    @ViewBuilder
    private var backgroundLayer: some View {
        if shop.selectedVisualMaterialKey == "backgroundImage",
           let backgroundImageURL = shop.backgroundImageURL,
           let url = URL(string: backgroundImageURL) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .empty:
                    backgroundGradient
                        .overlay(
                            ProgressView()
                                .tint(.white)
                        )
                    
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .overlay(Color.black.opacity(0.22))
                    
                case .failure:
                    backgroundGradient
                    
                @unknown default:
                    backgroundGradient
                }
            }
        } else {
            backgroundGradient
        }
    }
    
    private var backgroundGradient: LinearGradient {
        let pair = gradientPair(for: shop.selectedVisualMaterialKey)
        
        return LinearGradient(
            colors: [pair.start, pair.end],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    @ViewBuilder
    private func stampSlot(index: Int) -> some View {
        let isFilled = index < filledCount
        
        ZStack {
            Circle()
                .fill(isFilled ? stampColor.opacity(0.95) : Color.white.opacity(0.10))
                .frame(width: stampSize, height: stampSize)
                .overlay(
                    Circle()
                        .stroke(
                            isFilled ? Color.white.opacity(0.18) : Color.white.opacity(0.42),
                            style: StrokeStyle(lineWidth: 1.4, dash: isFilled ? [] : [6, 4])
                        )
                )
            
            if isFilled {
                stampSymbol
            } else {
                Text("\(index + 1)")
                    .font(.system(size: stampSize * 0.30, weight: .bold))
                    .foregroundColor(.white.opacity(0.40))
            }
        }
    }
    
    @ViewBuilder
    private var stampSymbol: some View {
        if shop.stampShape == .custom,
           let logoImageURL = shop.logoImageURL,
           let url = URL(string: logoImageURL) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .empty:
                    ProgressView()
                        .scaleEffect(0.65)
                        .tint(.white)
                    
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFit()
                        .padding(stampSize * 0.20)
                        .opacity(stampOpacity)
                    
                case .failure:
                    Image(systemName: shop.stampShape.systemImage)
                        .font(.system(size: stampSize * 0.42, weight: .bold))
                        .foregroundColor(.white.opacity(stampOpacity))
                    
                @unknown default:
                    Image(systemName: shop.stampShape.systemImage)
                        .font(.system(size: stampSize * 0.42, weight: .bold))
                        .foregroundColor(.white.opacity(stampOpacity))
                }
            }
        } else {
            Image(systemName: shop.stampShape.systemImage)
                .font(.system(size: stampSize * 0.42, weight: .bold))
                .foregroundColor(.white.opacity(stampOpacity))
        }
    }
    
    private func gradientPair(for key: String) -> (start: Color, end: Color) {
        switch key {
        case "customColor":
            let color = Color(hex: shop.customMaterialHex) ?? Color(red: 0.78, green: 0.64, blue: 0.48)
            return (color, color.opacity(0.90))
            
        case "mocha":
            return (
                Color(hex: "#C8A27A") ?? brandBrown,
                Color(hex: "#8B5E3C") ?? brandBrown
            )
            
        case "creamSunset":
            return (
                Color(hex: "#F2E1C2") ?? .orange,
                Color(hex: "#D6A77A") ?? .brown
            )
            
        case "berry":
            return (
                Color(hex: "#D96C75") ?? .pink,
                Color(hex: "#F2B880") ?? .orange
            )
            
        case "ocean":
            return (
                Color(hex: "#355C7D") ?? .blue,
                Color(hex: "#6C8FB3") ?? .cyan
            )
            
        case "emerald":
            return (
                Color(hex: "#159B86") ?? .green,
                Color(hex: "#7AD3C2") ?? .mint
            )
            
        case "violet":
            return (
                Color(hex: "#7A5AF8") ?? .purple,
                Color(hex: "#C084FC") ?? .pink
            )
            
        default:
            let color = Color(hex: shop.customMaterialHex) ?? brandBrown
            return (color, color.opacity(0.90))
        }
    }
}

// MARK: - Reward QR Sheet

struct RewardQRCodeSheet: View {
    let businessName: String
    let rewardText: String
    let availableRewards: Int
    let rewardPayload: String
    
    @Environment(\.dismiss) private var dismiss
    
    private let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 0) {
            dragIndicator
            
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    intro
                    
                    qrCard
                    
                    infoBox
                    
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }
    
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
            
            Text("Gewinn einlösen")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Color.clear.frame(width: 38, height: 38)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }
    
    private var intro: some View {
        VStack(spacing: 8) {
            Text("Beim Geschäft vorzeigen")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
            
            Text("Der Mitarbeiter scannt diesen Gewinn-QR. Dadurch wird deine Belohnung eingelöst.")
                .font(.system(size: 15))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 8)
        }
    }
    
    private var qrCard: some View {
        VStack(spacing: 22) {
            ZStack {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 285, height: 285)
                    .shadow(color: Color.black.opacity(0.06), radius: 18, x: 0, y: 8)
                
                QRCornerFrame()
                    .stroke(brandColor, lineWidth: 4)
                    .frame(width: 245, height: 245)
                
                if let qrImage = QRCodeGenerator.generateQRCode(from: rewardPayload) {
                    Image(uiImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 205, height: 205)
                } else {
                    Image(systemName: "qrcode")
                        .font(.system(size: 100, weight: .semibold))
                        .foregroundColor(brandColor.opacity(0.65))
                }
            }
            
            VStack(spacing: 6) {
                Text(businessName)
                    .font(.system(size: 20, weight: .bold))
                    .multilineTextAlignment(.center)
                
                Text(rewardText)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(brandColor)
                    .multilineTextAlignment(.center)
                
                Text("\(availableRewards)x verfügbar")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .background(Color.white)
        .cornerRadius(32)
        .shadow(color: Color.black.opacity(0.045), radius: 18, x: 0, y: 10)
    }
    
    private var infoBox: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "shield.checkered")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(brandColor)
            
            Text("Dieser QR-Code ist nur für die Belohnung bei diesem Geschäft gedacht. Nach dem Scan wird eine verfügbare Belohnung abgezogen.")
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
}
