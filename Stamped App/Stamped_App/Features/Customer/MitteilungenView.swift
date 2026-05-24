import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct MitteilungenView: View {
    let shops: [Shop]
    
    @EnvironmentObject var authVM: AuthViewModel
    
    @State private var notifications: [DigitalNotification] = []
    @State private var selectedFilter: NotificationFilter = .all
    @State private var selectedNotification: DigitalNotification? = nil
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    
    @AppStorage("baseNotificationsCreated") private var baseNotificationsCreated = false
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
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
                
                if let errorMessage {
                    errorBox(errorMessage)
                        .padding(.horizontal)
                        .padding(.top, 10)
                }
                
                ScrollView(showsIndicators: false) {
                    if isLoading {
                        loadingState
                    } else if filteredNotifications.isEmpty {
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
                .refreshable {
                    await refreshNotifications()
                }
            }
            .background(Color(.systemGray6).opacity(0.5))
            .onAppear {
                loadNotificationsFromFirestore()
            }
            .sheet(item: $selectedNotification) { notification in
                NotificationDetailSheet(
                    notification: notification,
                    shops: shops,
                    onClose: {
                        selectedNotification = nil
                    },
                    onUpdated: {
                        loadNotificationsFromFirestore()
                        authVM.loadCurrentUserProfile()
                    }
                )
                .environmentObject(authVM)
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
    
    // MARK: - Loading / Empty / Error
    
    private var loadingState: some View {
        VStack(spacing: 14) {
            Spacer()
            
            ProgressView()
                .tint(activeColor)
                .scaleEffect(1.1)
            
            Text("Mitteilungen werden geladen...")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.secondary)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, minHeight: 520)
    }
    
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
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.red)
                .font(.system(size: 15, weight: .semibold))
                .padding(.top, 1)
            
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.red)
                .lineSpacing(3)
            
            Spacer()
        }
        .padding(13)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
    }
    
    // MARK: - Actions
    
    private func openNotification(_ notification: DigitalNotification) {
        if let index = notifications.firstIndex(where: { $0.id == notification.id }) {
            notifications[index].isRead = true
            selectedNotification = notifications[index]
            updateNotificationReadState(notificationId: notification.id, isRead: true)
        } else {
            selectedNotification = notification
            updateNotificationReadState(notificationId: notification.id, isRead: true)
        }
    }
    
    private func deleteNotification(_ notification: DigitalNotification) {
        withAnimation(.spring()) {
            notifications.removeAll { $0.id == notification.id }
        }
        
        deleteNotificationFromFirestore(notification)
    }
    
    private func markAllAsRead() {
        withAnimation(.spring()) {
            for index in notifications.indices {
                notifications[index].isRead = true
            }
        }
        
        markAllAsReadInFirestore()
    }
    
    // MARK: - Firestore Paths
    
    private var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }
    
    private var notificationsRef: CollectionReference? {
        guard let currentUserId else { return nil }
        
        return Firestore.firestore()
            .collection("users")
            .document(currentUserId)
            .collection("notifications")
    }
    
    // MARK: - Firestore Loading
    
    private func loadNotificationsFromFirestore() {
        guard let notificationsRef else {
            errorMessage = "Du bist aktuell nicht eingeloggt."
            notifications = []
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        notificationsRef
            .order(by: "createdAt", descending: true)
            .getDocuments { snapshot, error in
                DispatchQueue.main.async {
                    self.isLoading = false
                    
                    if let error {
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    
                    let loaded = snapshot?.documents.compactMap { document in
                        DigitalNotification.fromFirestore(documentId: document.documentID, data: document.data())
                    } ?? []
                    
                    self.notifications = loaded
                    
                    if loaded.isEmpty && !self.baseNotificationsCreated {
                        self.createBaseNotificationsOnce()
                    }
                }
            }
    }
    
    private func createBaseNotificationsOnce() {
        guard let notificationsRef else { return }
        
        let base = Self.baseNotifications
        notifications = base
        baseNotificationsCreated = true
        
        for notification in base {
            notificationsRef
                .document(notification.id.uuidString)
                .setData(notification.firestoreData, merge: true) { error in
                    if let error {
                        print("Basis-Mitteilung konnte nicht gespeichert werden: \(error.localizedDescription)")
                    }
                }
        }
    }
    
    private func updateNotificationReadState(notificationId: UUID, isRead: Bool) {
        guard let notificationsRef else { return }
        
        notificationsRef
            .document(notificationId.uuidString)
            .setData([
                "isRead": isRead,
                "updatedAt": Timestamp(date: Date())
            ], merge: true) { error in
                if let error {
                    print("Mitteilung konnte nicht aktualisiert werden: \(error.localizedDescription)")
                }
            }
    }
    
    private func deleteNotificationFromFirestore(_ notification: DigitalNotification) {
        guard let notificationsRef else { return }
        
        notificationsRef
            .document(notification.id.uuidString)
            .delete { error in
                if let error {
                    print("Mitteilung konnte nicht gelöscht werden: \(error.localizedDescription)")
                }
            }
    }
    
    private func markAllAsReadInFirestore() {
        guard let notificationsRef else { return }
        
        for notification in notifications {
            notificationsRef
                .document(notification.id.uuidString)
                .setData([
                    "isRead": true,
                    "updatedAt": Timestamp(date: Date())
                ], merge: true) { error in
                    if let error {
                        print("Mitteilung konnte nicht als gelesen markiert werden: \(error.localizedDescription)")
                    }
                }
        }
    }
    
    private func refreshNotifications() async {
        await MainActor.run {
            loadNotificationsFromFirestore()
        }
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
                        Text(notification.statusBadgeText)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(notification.statusBadgeColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(notification.statusBadgeColor.opacity(0.10))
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
    let shops: [Shop]
    let onClose: () -> Void
    let onUpdated: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var shopStore: ShopStore
    
    @State private var isWorking = false
    @State private var actionError: String? = nil
    @State private var selectedShopForOffer: Shop? = nil
    
    private let responseService = EmployeeInvitationResponseService()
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
            
            if let actionError {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                    
                    Text(actionError)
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
            
            VStack(spacing: 12) {
                NotificationDetailInfoRow(label: "Typ", value: notification.kind.badgeTitle)
                
                if let relatedTitle = notification.relatedTitle {
                    NotificationDetailInfoRow(label: "Bezug", value: relatedTitle)
                }
                
                if let role = notification.role {
                    NotificationDetailInfoRow(label: "Rolle", value: role)
                }
                
                if let invitationStatus = notification.invitationStatus {
                    NotificationDetailInfoRow(label: "Einladung", value: readableInvitationStatus(invitationStatus))
                }
                
                NotificationDetailInfoRow(label: "Zeitpunkt", value: notification.fullDateText)
                NotificationDetailInfoRow(label: "Status", value: notification.isRead ? "Gelesen" : "Neu")
            }
            .padding(18)
            .background(Color(.systemGray6).opacity(0.65))
            .cornerRadius(18)
            .padding(.horizontal)
            
            if notification.kind == .invitation && notification.invitationStatus == "pending" {
                invitationActions
            } else {
                Button(action: handlePrimaryAction) {
                    Text(actionTitle)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(activeColor)
                        .cornerRadius(18)
                }
                .padding(.horizontal)
            }
            
            Button(action: closeSheet) {
                Text("Schließen")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.gray)
            }
            .disabled(isWorking)
            
            Spacer()
        }
        .padding(.bottom, 20)
        .presentationDetents([.medium, .large])
        .sheet(item: $selectedShopForOffer) { shop in
            NavigationStack {
                ShopDetailView(shop: shopStore.binding(for: shop))
            }
        }
    }
    
    private var invitationActions: some View {
        VStack(spacing: 12) {
            Button(action: acceptInvitation) {
                HStack(spacing: 10) {
                    if isWorking {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.85)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                    }
                    
                    Text(isWorking ? "Wird angenommen..." : "Einladung annehmen")
                }
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(activeColor)
                .cornerRadius(18)
            }
            .disabled(isWorking)
            
            Button(action: declineInvitation) {
                HStack(spacing: 10) {
                    Image(systemName: "xmark.circle.fill")
                    Text("Einladung ablehnen")
                }
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.red)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(Color.red.opacity(0.08))
                .cornerRadius(18)
            }
            .disabled(isWorking)
        }
        .padding(.horizontal)
    }
    
    private var actionTitle: String {
        switch notification.kind {
        case .invitation:
            if notification.invitationStatus == "accepted" {
                return "Angenommen"
            }
            
            if notification.invitationStatus == "declined" {
                return "Abgelehnt"
            }
            
            return "Einladung ansehen"
        case .offer:
            return "Angebot ansehen"
        case .reward:
            return "Belohnung ansehen"
        case .system:
            return "Verstanden"
        }
    }
    
    private func handlePrimaryAction() {
        switch notification.kind {
        case .offer:
            openOfferShop()
        default:
            closeSheet()
        }
    }

    private func openOfferShop() {
        actionError = nil

        let cleanBusinessId = notification.businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        guard !cleanBusinessId.isEmpty else {
            actionError = "Zu diesem Angebot wurde kein Geschäft gefunden."
            return
        }

        if let shop = shops.first(where: {
            ($0.businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") == cleanBusinessId
        }) {
            selectedShopForOffer = shop
        } else {
            actionError = "Dieses Geschäft konnte aktuell nicht geladen werden. Öffne kurz die Startseite und versuche es erneut."
        }
    }

    private func acceptInvitation() {
        actionError = nil
        isWorking = true
        
        responseService.acceptInvitation(notification: notification) { result in
            DispatchQueue.main.async {
                isWorking = false
                
                switch result {
                case .success:
                    authVM.loadCurrentUserProfile()
                    onUpdated()
                    closeSheet()
                    
                case .failure(let error):
                    actionError = error.localizedDescription
                }
            }
        }
    }
    
    private func declineInvitation() {
        actionError = nil
        isWorking = true
        
        responseService.declineInvitation(notification: notification) { result in
            DispatchQueue.main.async {
                isWorking = false
                
                switch result {
                case .success:
                    onUpdated()
                    closeSheet()
                    
                case .failure(let error):
                    actionError = error.localizedDescription
                }
            }
        }
    }
    
    private func closeSheet() {
        dismiss()
        onClose()
    }
    
    private func readableInvitationStatus(_ value: String) -> String {
        switch value {
        case "pending":
            return "Offen"
        case "accepted":
            return "Angenommen"
        case "declined":
            return "Abgelehnt"
        default:
            return value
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
    
    var businessId: String? = nil
    var businessName: String? = nil
    var invitationId: String? = nil
    var invitationStatus: String? = nil
    var role: String? = nil
    
    var firestoreData: [String: Any] {
        [
            "id": id.uuidString,
            "kind": kind.rawValue,
            "title": title,
            "message": message,
            "createdAt": Timestamp(date: createdAt),
            "isRead": isRead,
            "relatedTitle": relatedTitle ?? NSNull(),
            "sourceKey": sourceKey ?? NSNull(),
            "businessId": businessId ?? NSNull(),
            "businessName": businessName ?? NSNull(),
            "invitationId": invitationId ?? NSNull(),
            "invitationStatus": invitationStatus ?? NSNull(),
            "role": role ?? NSNull(),
            "updatedAt": Timestamp(date: Date())
        ]
    }
    
    static func fromFirestore(documentId: String, data: [String: Any]) -> DigitalNotification? {
        let idString = data["id"] as? String ?? documentId
        
        guard let id = UUID(uuidString: idString) else {
            return nil
        }
        
        let kindRaw = data["kind"] as? String ?? DigitalNotificationKind.system.rawValue
        let kind = DigitalNotificationKind(rawValue: kindRaw) ?? .system
        
        let title = data["title"] as? String ?? ""
        let message = data["message"] as? String ?? ""
        let isRead = data["isRead"] as? Bool ?? false
        let relatedTitle = data["relatedTitle"] as? String
        let sourceKey = data["sourceKey"] as? String
        
        let businessId = data["businessId"] as? String
        let businessName = data["businessName"] as? String
        let invitationId = data["invitationId"] as? String
        let invitationStatus = data["invitationStatus"] as? String
        let role = data["role"] as? String
        
        let timestamp = data["createdAt"] as? Timestamp
        let createdAt = timestamp?.dateValue() ?? Date()
        
        return DigitalNotification(
            id: id,
            kind: kind,
            title: title,
            message: message,
            createdAt: createdAt,
            isRead: isRead,
            relatedTitle: relatedTitle,
            sourceKey: sourceKey,
            businessId: businessId,
            businessName: businessName,
            invitationId: invitationId,
            invitationStatus: invitationStatus,
            role: role
        )
    }
    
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
    
    var statusBadgeText: String {
        if kind == .invitation {
            switch invitationStatus {
            case "pending":
                return "OFFEN"
            case "accepted":
                return "ANGENOMMEN"
            case "declined":
                return "ABGELEHNT"
            default:
                return kind.badgeTitle
            }
        }
        
        return kind.badgeTitle
    }
    
    var statusBadgeColor: Color {
        if kind == .invitation {
            switch invitationStatus {
            case "pending":
                return .orange
            case "accepted":
                return .green
            case "declined":
                return .red
            default:
                return kind.color
            }
        }
        
        return kind.color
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
