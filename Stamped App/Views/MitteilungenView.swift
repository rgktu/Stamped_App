import SwiftUI

struct MitteilungenView: View {
    let shops: [Shop]
    
    @State private var notifications: [DigitalNotification] = []
    @State private var selectedFilter: NotificationFilter = .all
    @State private var selectedNotification: DigitalNotification? = nil
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    private let storageKey = "local_app_notifications"
    private let deletedGeneratedKeysKey = "deleted_generated_notification_keys"
    private let generatedOfferPrefix = "offer_preview_"
    
    private var unreadCount: Int {
        notifications.filter { !$0.isRead }.count
    }
    
    private var filteredNotifications: [DigitalNotification] {
        notifications
            .filter { selectedFilter.matches($0) }
            .sorted { $0.createdAt > $1.createdAt }
    }
    
    private var notificationSections: [(title: String, items: [DigitalNotification])] {
        let today = filteredNotifications.filter { Calendar.current.isDateInToday($0.createdAt) }
        let yesterday = filteredNotifications.filter { Calendar.current.isDateInYesterday($0.createdAt) }
        let older = filteredNotifications.filter {
            !Calendar.current.isDateInToday($0.createdAt) &&
            !Calendar.current.isDateInYesterday($0.createdAt)
        }
        
        var result: [(title: String, items: [DigitalNotification])] = []
        
        if !today.isEmpty {
            result.append(("HEUTE", today))
        }
        
        if !yesterday.isEmpty {
            result.append(("GESTERN", yesterday))
        }
        
        if !older.isEmpty {
            result.append(("ÄLTER", older))
        }
        
        return result
    }
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                header
                
                filterBar
                
                ScrollView(showsIndicators: false) {
                    if filteredNotifications.isEmpty {
                        emptyState
                    } else {
                        VStack(alignment: .leading, spacing: 24) {
                            ForEach(Array(notificationSections.enumerated()), id: \.offset) { _, section in
                                notificationSection(title: section.title, items: section.items)
                            }
                            
                            Color.clear.frame(height: 120)
                        }
                        .padding(.top, 16)
                    }
                }
            }
            .background(Color(.systemGray6).opacity(0.5))
            .onAppear {
                loadNotifications()
                syncOfferNotificationsFromFavorites()
                removeInvalidGeneratedOfferNotifications()
            }
            .onChange(of: shops) { _, _ in
                syncOfferNotificationsFromFavorites()
                removeInvalidGeneratedOfferNotifications()
            }
            .sheet(item: $selectedNotification) { notification in
                NotificationDetailSheet(
                    notification: notification,
                    onClose: {
                        selectedNotification = nil
                    }
                )
            }
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Mitteilungen")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                    
                    Text(unreadCount == 0 ? "Alles gelesen" : "\(unreadCount) neue Mitteilung(en)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(unreadCount == 0 ? .gray : activeColor)
                }
                
                Spacer()
                
                if unreadCount > 0 {
                    Button(action: markAllAsRead) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Alle gelesen")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(activeColor)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(activeColor.opacity(0.10))
                        .cornerRadius(18)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }
    
    // MARK: - Filter
    
    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(NotificationFilter.allCases) { filter in
                    Button(action: {
                        withAnimation(.spring()) {
                            selectedFilter = filter
                        }
                    }) {
                        Text(filter.title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(selectedFilter == filter ? .white : .primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(selectedFilter == filter ? activeColor : Color.white)
                            .cornerRadius(22)
                            .overlay(
                                RoundedRectangle(cornerRadius: 22)
                                    .stroke(Color.gray.opacity(0.12), lineWidth: selectedFilter == filter ? 0 : 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 4)
        }
    }
    
    // MARK: - Sections
    
    private func notificationSection(title: String, items: [DigitalNotification]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(title)
                    .font(.caption)
                    .bold()
                    .foregroundColor(.gray)
                    .tracking(1.2)
                
                Spacer()
                
                let newCount = items.filter { !$0.isRead }.count
                
                if newCount > 0 {
                    Text("\(newCount) NEU")
                        .font(.caption2)
                        .bold()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(activeColor.opacity(0.15))
                        .foregroundColor(activeColor)
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal)
            
            VStack(spacing: 12) {
                ForEach(items) { notification in
                    NotificationRowCard(
                        notification: notification,
                        onTap: {
                            openNotification(notification)
                        },
                        onDelete: {
                            deleteNotification(notification)
                        }
                    )
                }
            }
            .padding(.horizontal)
        }
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            
            Image(systemName: selectedFilter.emptyIcon)
                .font(.system(size: 46, weight: .semibold))
                .foregroundColor(activeColor.opacity(0.52))
            
            Text(selectedFilter.emptyTitle)
                .font(.system(size: 22, weight: .bold))
            
            Text(selectedFilter.emptyText)
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 42)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, minHeight: 520)
    }
    
    // MARK: - Actions
    
    private func openNotification(_ notification: DigitalNotification) {
        if let index = notifications.firstIndex(where: { $0.id == notification.id }) {
            notifications[index].isRead = true
            saveNotifications()
            selectedNotification = notifications[index]
        } else {
            selectedNotification = notification
        }
    }
    
    private func deleteNotification(_ notification: DigitalNotification) {
        withAnimation(.spring()) {
            if let sourceKey = notification.sourceKey,
               sourceKey.hasPrefix(generatedOfferPrefix) {
                saveDeletedGeneratedKey(sourceKey)
            }
            
            notifications.removeAll { $0.id == notification.id }
            saveNotifications()
        }
    }
    
    private func markAllAsRead() {
        withAnimation(.spring()) {
            for index in notifications.indices {
                notifications[index].isRead = true
            }
            
            saveNotifications()
        }
    }
    
    // MARK: - Loading / Saving
    
    private func loadNotifications() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([DigitalNotification].self, from: data) else {
            notifications = Self.baseNotifications
            saveNotifications()
            return
        }
        
        notifications = decoded
    }
    
    private func saveNotifications() {
        guard let data = try? JSONEncoder().encode(notifications) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }
    
    // MARK: - Favorite Offer Sync
    
    private var validFavoriteOfferShops: [Shop] {
        shops
            .filter { !$0.isOwnBusiness || $0.isFavorite }
            .filter { $0.isFavorite }
            .filter { !$0.visibleOffers.isEmpty }
    }
    
    private func syncOfferNotificationsFromFavorites() {
        var changed = false
        
        let favoriteShops = validFavoriteOfferShops
        
        let validGeneratedKeys = Set(
            favoriteShops.flatMap { shop in
                shop.visibleOffers.map { offer in
                    generatedOfferSourceKey(shop: shop, offer: offer)
                }
            }
        )
        
        let beforeCount = notifications.count
        
        notifications.removeAll { notification in
            guard let sourceKey = notification.sourceKey,
                  sourceKey.hasPrefix(generatedOfferPrefix) else {
                return false
            }
            
            return !validGeneratedKeys.contains(sourceKey)
        }
        
        if notifications.count != beforeCount {
            changed = true
        }
        
        let deletedKeys = loadDeletedGeneratedKeys()
        var existingKeys = Set(notifications.compactMap { $0.sourceKey })
        
        var insertOffset: TimeInterval = 0
        
        for shop in favoriteShops {
            for offer in shop.visibleOffers {
                let sourceKey = generatedOfferSourceKey(shop: shop, offer: offer)
                
                guard !existingKeys.contains(sourceKey) else {
                    continue
                }
                
                guard !deletedKeys.contains(sourceKey) else {
                    continue
                }
                
                let notification = DigitalNotification(
                    kind: .offer,
                    title: "\(shop.name): \(offer.title)",
                    message: offer.description,
                    createdAt: Date().addingTimeInterval(-insertOffset),
                    isRead: false,
                    relatedTitle: shop.name,
                    sourceKey: sourceKey
                )
                
                notifications.append(notification)
                existingKeys.insert(sourceKey)
                insertOffset += 180
                changed = true
            }
        }
        
        if changed {
            saveNotifications()
        }
    }
    
    private func removeInvalidGeneratedOfferNotifications() {
        let validGeneratedKeys = Set(
            validFavoriteOfferShops.flatMap { shop in
                shop.visibleOffers.map { offer in
                    generatedOfferSourceKey(shop: shop, offer: offer)
                }
            }
        )
        
        let beforeCount = notifications.count
        
        notifications.removeAll { notification in
            guard let sourceKey = notification.sourceKey,
                  sourceKey.hasPrefix(generatedOfferPrefix) else {
                return false
            }
            
            return !validGeneratedKeys.contains(sourceKey)
        }
        
        if notifications.count != beforeCount {
            saveNotifications()
        }
    }
    
    private func generatedOfferSourceKey(shop: Shop, offer: ShopOffer) -> String {
        let cleanShop = cleanKeyPart(shop.name)
        let cleanOffer = cleanKeyPart(offer.title)
        return "\(generatedOfferPrefix)\(cleanShop)_\(cleanOffer)"
    }
    
    private func cleanKeyPart(_ value: String) -> String {
        value
            .lowercased()
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "ä", with: "ae")
            .replacingOccurrences(of: "ö", with: "oe")
            .replacingOccurrences(of: "ü", with: "ue")
            .replacingOccurrences(of: "ß", with: "ss")
            .filter { $0.isLetter || $0.isNumber || $0 == "_" }
    }
    
    private func loadDeletedGeneratedKeys() -> Set<String> {
        guard let data = UserDefaults.standard.data(forKey: deletedGeneratedKeysKey),
              let decoded = try? JSONDecoder().decode([String].self, from: data) else {
            return []
        }
        
        return Set(decoded)
    }
    
    private func saveDeletedGeneratedKey(_ key: String) {
        var keys = loadDeletedGeneratedKeys()
        keys.insert(key)
        
        guard let data = try? JSONEncoder().encode(Array(keys)) else { return }
        UserDefaults.standard.set(data, forKey: deletedGeneratedKeysKey)
    }
    
    // MARK: - Base Data
    
    private static var baseNotifications: [DigitalNotification] {
        [
            DigitalNotification(
                kind: .system,
                title: "Willkommen bei Stamped",
                message: "Hier erscheinen später Einladungen, Belohnungen, Angebote deiner Favoriten und wichtige Hinweise.",
                createdAt: Date().addingTimeInterval(-60 * 10),
                isRead: false,
                relatedTitle: "Stamped"
            ),
            DigitalNotification(
                kind: .system,
                title: "Dein Profil ist vorbereitet",
                message: "Vervollständige dein Profil, damit Angebote und Empfehlungen später besser zu dir passen.",
                createdAt: Date().addingTimeInterval(-60 * 60 * 24),
                isRead: true,
                relatedTitle: "Profil"
            )
        ]
    }
}

// MARK: - Notification Row

struct NotificationRowCard: View {
    let notification: DigitalNotification
    let onTap: () -> Void
    let onDelete: () -> Void
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 15) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(notification.kind.color.opacity(0.15))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: notification.kind.icon)
                        .foregroundColor(notification.kind.color)
                        .font(.system(size: 20, weight: .semibold))
                }
                
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .top) {
                        Text(notification.title)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.black)
                            .lineLimit(2)
                        
                        Spacer()
                        
                        Text(notification.timeText)
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundColor(.gray)
                    }
                    
                    Text(notification.message)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    HStack(spacing: 6) {
                        Text(notification.kind.badgeTitle)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(notification.kind.color)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(notification.kind.color.opacity(0.10))
                            .cornerRadius(10)
                        
                        if let relatedTitle = notification.relatedTitle {
                            Text(relatedTitle)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.gray)
                                .lineLimit(1)
                        }
                    }
                    .padding(.top, 3)
                }
                
                VStack(spacing: 12) {
                    if !notification.isRead {
                        Circle()
                            .fill(activeColor)
                            .frame(width: 8, height: 8)
                            .padding(.top, 5)
                    }
                    
                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.gray.opacity(0.55))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(15)
            .background(notification.isRead ? Color.white : activeColor.opacity(0.045))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(notification.isRead ? Color.clear : activeColor.opacity(0.10), lineWidth: 1)
            )
            .cornerRadius(20)
            .shadow(color: Color.black.opacity(0.025), radius: 10, x: 0, y: 5)
            .contextMenu {
                Button {
                    onTap()
                } label: {
                    Label("Öffnen", systemImage: "arrow.up.right.square")
                }
                
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("Löschen", systemImage: "trash")
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Detail Sheet

struct NotificationDetailSheet: View {
    let notification: DigitalNotification
    let onClose: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 24) {
            Capsule()
                .fill(Color.gray.opacity(0.25))
                .frame(width: 42, height: 5)
                .padding(.top, 10)
            
            ZStack {
                Circle()
                    .fill(notification.kind.color.opacity(0.14))
                    .frame(width: 82, height: 82)
                
                Image(systemName: notification.kind.icon)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundColor(notification.kind.color)
            }
            
            VStack(spacing: 8) {
                Text(notification.title)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                
                Text(notification.message)
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 12)
            }
            
            VStack(spacing: 12) {
                NotificationDetailInfoRow(label: "Typ", value: notification.kind.badgeTitle)
                
                if let relatedTitle = notification.relatedTitle {
                    NotificationDetailInfoRow(label: "Bezug", value: relatedTitle)
                }
                
                NotificationDetailInfoRow(label: "Zeitpunkt", value: notification.fullDateText)
                NotificationDetailInfoRow(label: "Status", value: notification.isRead ? "Gelesen" : "Neu")
            }
            .padding(18)
            .background(Color(.systemGray6).opacity(0.65))
            .cornerRadius(18)
            .padding(.horizontal)
            
            Button(action: {
                dismiss()
                onClose()
            }) {
                Text(actionTitle)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(activeColor)
                    .cornerRadius(18)
            }
            .padding(.horizontal)
            
            Button(action: {
                dismiss()
                onClose()
            }) {
                Text("Schließen")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.gray)
            }
            
            Spacer()
        }
        .padding(.bottom, 20)
        .presentationDetents([.medium, .large])
    }
    
    private var actionTitle: String {
        switch notification.kind {
        case .invitation:
            return "Einladung ansehen"
        case .offer:
            return "Angebot ansehen"
        case .reward:
            return "Belohnung ansehen"
        case .system:
            return "Verstanden"
        }
    }
}

struct NotificationDetailInfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 14))
                .foregroundColor(.gray)
            
            Spacer()
            
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
                .multilineTextAlignment(.trailing)
        }
    }
}

// MARK: - Models

struct DigitalNotification: Identifiable, Codable, Equatable, Hashable {
    var id: UUID = UUID()
    var kind: DigitalNotificationKind
    var title: String
    var message: String
    var createdAt: Date
    var isRead: Bool
    var relatedTitle: String?
    var sourceKey: String? = nil
    
    var timeText: String {
        let calendar = Calendar.current
        let now = Date()
        
        if calendar.isDateInToday(createdAt) {
            let minutes = calendar.dateComponents([.minute], from: createdAt, to: now).minute ?? 0
            
            if minutes < 1 {
                return "JETZT"
            }
            
            if minutes < 60 {
                return "\(minutes)m"
            }
            
            let hours = max(1, calendar.dateComponents([.hour], from: createdAt, to: now).hour ?? 1)
            return "\(hours)h"
        }
        
        if calendar.isDateInYesterday(createdAt) {
            return "GESTERN"
        }
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .short
        return formatter.string(from: createdAt)
    }
    
    var fullDateText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: createdAt)
    }
}

enum DigitalNotificationKind: String, Codable, CaseIterable {
    case invitation
    case offer
    case reward
    case system
    
    var icon: String {
        switch self {
        case .invitation:
            return "paperplane.fill"
        case .offer:
            return "star.circle.fill"
        case .reward:
            return "gift.fill"
        case .system:
            return "person.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .invitation:
            return .orange
        case .offer:
            return .blue
        case .reward:
            return .green
        case .system:
            return .gray
        }
    }
    
    var badgeTitle: String {
        switch self {
        case .invitation:
            return "EINLADUNG"
        case .offer:
            return "ANGEBOT"
        case .reward:
            return "BELOHNUNG"
        case .system:
            return "SYSTEM"
        }
    }
}

enum NotificationFilter: String, CaseIterable, Identifiable {
    case all
    case unread
    case invitations
    case offers
    case rewards
    case system
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .all:
            return "Alle"
        case .unread:
            return "Neu"
        case .invitations:
            return "Einladungen"
        case .offers:
            return "Angebote"
        case .rewards:
            return "Belohnungen"
        case .system:
            return "System"
        }
    }
    
    func matches(_ notification: DigitalNotification) -> Bool {
        switch self {
        case .all:
            return true
        case .unread:
            return !notification.isRead
        case .invitations:
            return notification.kind == .invitation
        case .offers:
            return notification.kind == .offer
        case .rewards:
            return notification.kind == .reward
        case .system:
            return notification.kind == .system
        }
    }
    
    var emptyIcon: String {
        switch self {
        case .all:
            return "bell.slash"
        case .unread:
            return "checkmark.circle"
        case .invitations:
            return "paperplane"
        case .offers:
            return "star"
        case .rewards:
            return "gift"
        case .system:
            return "gearshape"
        }
    }
    
    var emptyTitle: String {
        switch self {
        case .all:
            return "Keine Mitteilungen"
        case .unread:
            return "Alles gelesen"
        case .invitations:
            return "Keine Einladungen"
        case .offers:
            return "Keine Angebote"
        case .rewards:
            return "Keine Belohnungen"
        case .system:
            return "Keine Systemmeldungen"
        }
    }
    
    var emptyText: String {
        switch self {
        case .all:
            return "Sobald es Neuigkeiten, Einladungen oder Belohnungen gibt, erscheinen sie hier."
        case .unread:
            return "Du hast aktuell keine ungelesenen Mitteilungen."
        case .invitations:
            return "Wenn dich ein Geschäft als Mitarbeiter einlädt, erscheint die Einladung hier."
        case .offers:
            return "Angebote deiner favorisierten Geschäfte erscheinen hier."
        case .rewards:
            return "Freigeschaltete Belohnungen werden hier angezeigt."
        case .system:
            return "Wichtige App-Hinweise und Profilmeldungen erscheinen hier."
        }
    }
}
