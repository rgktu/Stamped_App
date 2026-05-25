//
//  BusinessFollowersView.swift
//  Stamped_App
//
//  Created by Göktu Sen on 25.05.26.
//

import SwiftUI
import FirebaseFirestore

struct BusinessFollowersView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var followers: [BusinessFollower] = []
    @State private var searchText = ""
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    
    private let db = Firestore.firestore()
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var filteredFollowers: [BusinessFollower] {
        followers.filter { follower in
            searchText.isEmpty ||
            follower.customerName.localizedCaseInsensitiveContains(searchText) ||
            follower.customerEmail.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    summaryCard
                    
                    if let errorMessage {
                        errorBox(errorMessage)
                    }
                    
                    searchBar
                    
                    if isLoading {
                        loadingState
                    } else if filteredFollowers.isEmpty {
                        emptyState
                    } else {
                        VStack(spacing: 12) {
                            ForEach(filteredFollowers) { follower in
                                
                                NavigationLink(
                                    destination:
                                        BusinessFollowerDetailView(
                                            follower: follower
                                        )
                                        .environmentObject(businessStore)
                                        .environmentObject(authVM)
                                ) {
                                    BusinessFollowerRow(follower: follower)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    
                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .onAppear {
            loadFollowers()
        }
    }
    
    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Follower")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Button(action: loadFollowers) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(brandBrown)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 18)
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(brandBrown.opacity(0.12))
                    .frame(width: 56, height: 56)
                    .overlay(
                        Image(systemName: "heart.fill")
                            .font(.system(size: 23, weight: .semibold))
                            .foregroundColor(.red)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(followers.count) Follower")
                        .font(.system(size: 23, weight: .bold, design: .rounded))
                    
                    Text("Kunden, die deinem Geschäft folgen.")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(brandBrown)
                
                Text("Follower können später automatische Angebots- und Push-Benachrichtigungen erhalten.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            .padding(12)
            .background(brandBrown.opacity(0.07))
            .cornerRadius(14)
        }
        .padding(18)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
    
    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.gray)
            
            TextField("Follower suchen...", text: $searchText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            
            if !searchText.isEmpty {
                Button(action: {
                    searchText = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray.opacity(0.55))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
    }
    
    private var loadingState: some View {
        VStack(spacing: 14) {
            ProgressView()
                .tint(brandBrown)
            
            Text("Follower werden geladen...")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.secondary)
        }
        .padding(40)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(20)
    }
    
    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: searchText.isEmpty ? "heart.slash" : "magnifyingglass")
                .font(.system(size: 42, weight: .semibold))
                .foregroundColor(brandBrown.opacity(0.50))
            
            Text(searchText.isEmpty ? "Noch keine Follower" : "Keine Treffer")
                .font(.system(size: 21, weight: .bold))
            
            Text(searchText.isEmpty ? "Sobald Kunden deinem Geschäft folgen, erscheinen sie hier." : "Es wurde kein passender Follower gefunden.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(34)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(20)
    }
    
    private func loadFollowers() {
        let cleanBusinessId = authVM.businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            errorMessage = "Keine Business-ID gefunden."
            followers = []
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        db.collection("businesses")
            .document(cleanBusinessId)
            .collection("followers")
            .order(by: "updatedAt", descending: true)
            .getDocuments { snapshot, error in
                DispatchQueue.main.async {
                    isLoading = false
                    
                    if let error {
                        errorMessage = error.localizedDescription
                        followers = []
                        return
                    }
                    
                    followers = snapshot?.documents.compactMap {
                        BusinessFollower(documentId: $0.documentID, data: $0.data())
                    } ?? []
                }
            }
    }
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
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
    }
}

// MARK: - Row

struct BusinessFollowerRow: View {
    let follower: BusinessFollower
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(brandBrown.opacity(0.16))
                .frame(width: 58, height: 58)
                .overlay(
                    Text(follower.initials)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(brandBrown)
                )
            
            VStack(alignment: .leading, spacing: 5) {
                Text(follower.customerName)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(follower.customerEmail.isEmpty ? "Keine E-Mail hinterlegt" : follower.customerEmail)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                Text("Folgt seit \(follower.followedAtText)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(brandBrown)
            }
            
            Spacer()
            
            Image(systemName: "heart.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.red)
        }
        .padding(15)
        .background(Color.white)
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.035), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Model

struct BusinessFollower: Identifiable {
    let id: String
    let userId: String
    let businessId: String
    let businessName: String
    let customerName: String
    let customerEmail: String
    let followedAt: Date
    let updatedAt: Date
    
    init?(documentId: String, data: [String: Any]) {
        self.id = documentId
        self.userId = data["userId"] as? String ?? documentId
        self.businessId = data["businessId"] as? String ?? ""
        self.businessName = data["businessName"] as? String ?? ""
        self.customerName = data["customerName"] as? String ?? data["businessName"] as? String ?? "Follower"
        self.customerEmail = data["customerEmail"] as? String ?? ""
        self.followedAt = (data["followedAt"] as? Timestamp)?.dateValue()
            ?? (data["createdAt"] as? Timestamp)?.dateValue()
            ?? Date()
        self.updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
    }
    
    var initials: String {
        let parts = customerName
            .split(separator: " ")
            .map(String.init)
        
        if parts.count >= 2 {
            return "\(parts[0].prefix(1))\(parts[1].prefix(1))".uppercased()
        }
        
        return String(customerName.prefix(2)).uppercased()
    }
    
    var followedAtText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .medium
        return formatter.string(from: followedAt)
    }
}

// MARK: - Detail View

struct BusinessFollowerDetailView: View {
    
    let follower: BusinessFollower
    
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var customMessage = ""
    @State private var isSending = false
    @State private var successMessage: String? = nil
    @State private var errorMessage: String? = nil
    
    private let db = Firestore.firestore()
    
    private let brandBrown =
    Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                
                // HEADER
                
                VStack(spacing: 14) {
                    Circle()
                        .fill(brandBrown.opacity(0.15))
                        .frame(width: 100, height: 100)
                        .overlay(
                            Text(follower.initials)
                                .font(.system(size: 30, weight: .bold))
                                .foregroundColor(brandBrown)
                        )
                    
                    Text(follower.customerName)
                        .font(.system(size: 28, weight: .bold))
                    
                    Text(
                        follower.customerEmail.isEmpty
                        ? "Keine E-Mail"
                        : follower.customerEmail
                    )
                    .foregroundColor(.secondary)
                }
                .padding(.top, 20)
                
                // INFO
                
                VStack(spacing: 14) {
                    
                    infoRow(
                        icon: "calendar",
                        title: "Follower seit",
                        value: follower.followedAtText
                    )
                    
                    infoRow(
                        icon: "heart.fill",
                        title: "Status",
                        value: "Follower"
                    )
                    
                    infoRow(
                        icon: "gift.fill",
                        title: "Stammkunde",
                        value: "Noch keine Daten"
                    )
                }
                .padding(18)
                .background(Color.white)
                .cornerRadius(22)
                
                // PUSH
                
                VStack(alignment: .leading, spacing: 16) {
                    
                    Text("Individuelle Push-Nachricht")
                        .font(.system(size: 20, weight: .bold))
                    
                    TextEditor(text: $customMessage)
                        .frame(height: 140)
                        .padding(10)
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                    
                    Button(action: {
                        sendPush()
                    }) {
                        HStack {
                            if isSending {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "paperplane.fill")
                            }
                            
                            Text(
                                isSending
                                ? "Wird gesendet..."
                                : "Push senden"
                            )
                            .fontWeight(.bold)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(brandBrown)
                        .cornerRadius(18)
                    }
                    .disabled(
                        customMessage.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty || isSending
                    )
                    
                    if let successMessage {
                        Text(successMessage)
                            .foregroundColor(.green)
                            .fontWeight(.semibold)
                    }
                    
                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .fontWeight(.semibold)
                    }
                }
                .padding(20)
                .background(Color.white)
                .cornerRadius(22)
            }
            .padding()
        }
        .background(Color(.systemGray6))
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: {
                    dismiss()
                }) {
                    Image(systemName: "arrow.left")
                        .foregroundColor(.black)
                }
            }
        }
    }
    
    // MARK: - SEND PUSH
    
    private func sendPush() {
        
        let cleanMessage =
        customMessage.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        
        guard !cleanMessage.isEmpty else {
            return
        }
        
        isSending = true
        successMessage = nil
        errorMessage = nil
        
        db.collection("users")
            .document(follower.userId)
            .collection("notifications")
            .addDocument(data: [
                "type": "customBusinessPush",
                "title": "Nachricht von \(follower.businessName)",
                "message": cleanMessage,
                "businessId": follower.businessId,
                "createdAt": FieldValue.serverTimestamp(),
                "isRead": false,
            ]) { error in
                
                DispatchQueue.main.async {
                    
                    isSending = false
                    
                    if let error {
                        errorMessage =
                        error.localizedDescription
                        
                        return
                    }
                    
                    successMessage =
                    "Push erfolgreich gesendet."
                    
                    customMessage = ""
                }
            }
    }
    
    // MARK: - INFO ROW
    
    private func infoRow(
        icon: String,
        title: String,
        value: String
    ) -> some View {
        
        HStack(spacing: 14) {
            
            Image(systemName: icon)
                .foregroundColor(brandBrown)
                .frame(width: 26)
            
            VStack(alignment: .leading, spacing: 3) {
                
                Text(title)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.system(size: 16, weight: .bold))
            }
            
            Spacer()
        }
    }
}
