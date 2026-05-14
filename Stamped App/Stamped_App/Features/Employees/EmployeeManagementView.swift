import SwiftUI
import FirebaseFirestore

struct EmployeeManagementView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var searchText = ""
    @State private var showInviteView = false
    
    @State private var liveEmployees: [Employee] = []
    @State private var liveInvitations: [EmployeeInvitation] = []
    @State private var syncError: String? = nil
    
    @State private var employeesListener: ListenerRegistration? = nil
    @State private var invitationsListener: ListenerRegistration? = nil
    
    @State private var employeeToDelete: Employee? = nil
    @State private var showDeleteEmployeeAlert = false
    @State private var isDeletingEmployee = false
    
    private let employeeService = BusinessEmployeeService()
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var employees: [Employee] {
        liveEmployees.filter { employee in
            searchText.isEmpty ||
            employee.name.localizedCaseInsensitiveContains(searchText) ||
            employee.role.localizedCaseInsensitiveContains(searchText) ||
            employee.email.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    private var invitations: [EmployeeInvitation] {
        liveInvitations.filter { invitation in
            searchText.isEmpty ||
            invitation.email.localizedCaseInsensitiveContains(searchText) ||
            invitation.role.localizedCaseInsensitiveContains(searchText) ||
            invitation.status.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    private var pendingInvitations: [EmployeeInvitation] {
        liveInvitations.filter { invitation in
            normalizedStatus(invitation.status) == "ausstehend"
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            if authVM.canManageEmployees {
                adminContent
            } else {
                accessDeniedContent
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: $showInviteView) {
            EmployeeInviteView(showInviteView: $showInviteView)
                .environmentObject(businessStore)
                .environmentObject(authVM)
        }
        .onAppear {
            startLiveSync()
        }
        .onDisappear {
            stopLiveSync()
        }
        .alert("Mitarbeiter entfernen?", isPresented: $showDeleteEmployeeAlert) {
            Button("Abbrechen", role: .cancel) {
                employeeToDelete = nil
            }
            
            Button("Entfernen", role: .destructive) {
                if let employeeToDelete {
                    removeEmployee(employeeToDelete)
                }
            }
        } message: {
            Text("Dieser Mitarbeiter verliert den Zugriff auf dein Geschäft.")
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Mitarbeiter")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.primary)
            
            Spacer()
            
            Button(action: {
                startLiveSync()
            }) {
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
    
    // MARK: - Admin Content
    
    private var adminContent: some View {
        ZStack(alignment: .bottom) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    summaryCard
                    
                    if let syncError {
                        errorBox(syncError)
                    }
                    
                    searchBar
                    
                    if employees.isEmpty && invitations.isEmpty {
                        emptyState
                    } else {
                        if !employees.isEmpty {
                            sectionTitle("AKTIVE MITARBEITER")
                            
                            VStack(spacing: 12) {
                                ForEach(employees) { employee in
                                    EmployeeRow(employee: employee)
                                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                            Button(role: .destructive) {
                                                employeeToDelete = employee
                                                showDeleteEmployeeAlert = true
                                            } label: {
                                                Label("Entfernen", systemImage: "trash")
                                            }
                                        }
                                        .contextMenu {
                                            Button(role: .destructive) {
                                                employeeToDelete = employee
                                                showDeleteEmployeeAlert = true
                                            } label: {
                                                Label("Mitarbeiter entfernen", systemImage: "trash")
                                            }
                                        }
                                }
                            }
                        }
                        
                        if !invitations.isEmpty {
                            sectionTitle("EINLADUNGEN")
                            
                            VStack(spacing: 12) {
                                ForEach(invitations) { invitation in
                                    InvitationRow(invitation: invitation)
                                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                            if normalizedStatus(invitation.status) == "ausstehend" {
                                                Button(role: .destructive) {
                                                    cancelInvitation(invitation)
                                                } label: {
                                                    Label("Abbrechen", systemImage: "xmark.circle")
                                                }
                                            }
                                        }
                                        .contextMenu {
                                            if normalizedStatus(invitation.status) == "ausstehend" {
                                                Button(role: .destructive) {
                                                    cancelInvitation(invitation)
                                                } label: {
                                                    Label("Einladung abbrechen", systemImage: "xmark.circle")
                                                }
                                            }
                                        }
                                }
                            }
                        }
                    }
                    
                    storeInfoFooter
                    
                    Spacer(minLength: 180)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
            }
            
            inviteButtonBackground
        }
    }
    
    // MARK: - Access Denied
    
    private var accessDeniedContent: some View {
        VStack(spacing: 18) {
            Spacer()
            
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 54, weight: .semibold))
                .foregroundColor(.orange.opacity(0.75))
            
            Text("Kein Zugriff")
                .font(.system(size: 24, weight: .bold, design: .rounded))
            
            Text("Die Mitarbeiterverwaltung ist nur für Admins sichtbar. Mitarbeiter können Kunden scannen und Stempel vergeben, aber keine Rollen oder Einladungen verwalten.")
                .font(.system(size: 15))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 36)
            
            Button(action: { dismiss() }) {
                Text("Zurück")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(brandBrown)
                    .cornerRadius(18)
            }
            .padding(.horizontal, 28)
            .padding(.top, 10)
            
            Spacer()
        }
    }
    
    // MARK: - Components
    
    private var summaryCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 18)
                    .fill(brandBrown.opacity(0.12))
                    .frame(width: 58, height: 58)
                    .overlay(
                        Image(systemName: "person.2.badge.gearshape.fill")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(brandBrown)
                    )
                
                VStack(alignment: .leading, spacing: 5) {
                    Text("\(liveEmployees.count) Mitarbeiter")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    
                    Text("\(pendingInvitations.count) Einladung(en) ausstehend")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                }
                
                Spacer()
            }
            
            Divider()
            
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle")
                    .foregroundColor(brandBrown)
                
                Text("Einladungen werden über die Mitteilungen-Funktion verschickt. Der Nutzer muss bereits einen Stamped-Account mit dieser E-Mail haben.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
    
    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 18))
                .foregroundColor(.gray)
            
            TextField("Suchen...", text: $searchText)
                .font(.system(size: 15))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            
            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray.opacity(0.45))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2.badge.plus")
                .font(.system(size: 38, weight: .semibold))
                .foregroundColor(brandBrown.opacity(0.55))
            
            Text("Noch keine Mitarbeiter")
                .font(.system(size: 19, weight: .bold))
                .foregroundColor(.primary)
            
            Text("Lade Mitarbeiter per E-Mail ein. Die Einladung erscheint beim Nutzer direkt in den Mitteilungen.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 38)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(20)
    }
    
    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .bold))
            .tracking(1.4)
            .foregroundColor(brandBrown.opacity(0.8))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 4)
    }
    
    private var storeInfoFooter: some View {
        VStack(spacing: 6) {
            Text("Gesamt: \(liveEmployees.count) aktive Mitarbeiter")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(brandBrown)
            
            if !pendingInvitations.isEmpty {
                Text("\(pendingInvitations.count) Einladung(en) ausstehend")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.gray)
            }
            
            Text("STORE ID: \(businessStore.storeId)")
                .font(.system(size: 12, weight: .semibold))
                .tracking(2)
                .foregroundColor(.gray.opacity(0.35))
        }
        .padding(.top, 12)
    }
    
    private var inviteButtonBackground: some View {
        VStack {
            Spacer()
            
            Button(action: {
                showInviteView = true
            }) {
                HStack(spacing: 10) {
                    Image(systemName: "person.badge.plus")
                        .font(.system(size: 19, weight: .bold))
                    
                    Text("Mitarbeiter einladen")
                        .font(.system(size: 18, weight: .bold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(brandBrown)
                .cornerRadius(14)
                .shadow(color: brandBrown.opacity(0.25), radius: 14, x: 0, y: 8)
                .padding(.horizontal, 24)
                .padding(.top, 14)
                .padding(.bottom, 78)
                .background(
                    LinearGradient(
                        colors: [
                            Color(.systemGray6).opacity(0),
                            Color(.systemGray6).opacity(0.95),
                            Color(.systemGray6)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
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
    
    // MARK: - Firestore Live Sync
    
    private func startLiveSync() {
        syncError = nil
        stopLiveSync()
        
        employeesListener = employeeService.listenToEmployees(
            businessId: authVM.businessId,
            onUpdate: { employees in
                DispatchQueue.main.async {
                    liveEmployees = employees
                    businessStore.employees = employees
                    businessStore.syncStats()
                }
            },
            onError: { error in
                DispatchQueue.main.async {
                    syncError = error
                }
            }
        )
        
        invitationsListener = employeeService.listenToPendingInvitations(
            businessId: authVM.businessId,
            onUpdate: { invitations in
                DispatchQueue.main.async {
                    liveInvitations = invitations
                    businessStore.employeeInvitations = invitations
                    businessStore.syncStats()
                }
            },
            onError: { error in
                DispatchQueue.main.async {
                    syncError = error
                }
            }
        )
    }
    
    private func stopLiveSync() {
        employeesListener?.remove()
        invitationsListener?.remove()
        employeesListener = nil
        invitationsListener = nil
    }
    
    private func removeEmployee(_ employee: Employee) {
        guard !isDeletingEmployee else { return }
        
        isDeletingEmployee = true
        syncError = nil
        
        employeeService.deleteEmployee(
            businessId: authVM.businessId,
            employee: employee
        ) { result in
            DispatchQueue.main.async {
                isDeletingEmployee = false
                
                switch result {
                case .success:
                    withAnimation(.spring()) {
                        liveEmployees.removeAll { $0.id == employee.id || $0.userId == employee.userId }
                        businessStore.employees.removeAll { $0.id == employee.id || $0.userId == employee.userId }
                    }
                    businessStore.syncStats()
                    employeeToDelete = nil
                    
                case .failure(let error):
                    syncError = error.localizedDescription
                    employeeToDelete = nil
                }
            }
        }
    }
    
    private func cancelInvitation(_ invitation: EmployeeInvitation) {
        syncError = nil
        
        employeeService.cancelInvitation(
            businessId: authVM.businessId,
            invitation: invitation
        ) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    withAnimation(.spring()) {
                        liveInvitations.removeAll { $0.id == invitation.id }
                        businessStore.employeeInvitations.removeAll { $0.id == invitation.id }
                    }
                    businessStore.syncStats()
                    
                case .failure(let error):
                    syncError = error.localizedDescription
                }
            }
        }
    }
    
    private func normalizedStatus(_ status: String) -> String {
        status
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }
}

// MARK: - Employee Row

struct EmployeeRow: View {
    let employee: Employee
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(spacing: 15) {
            Circle()
                .fill(employee.avatarColor)
                .frame(width: 58, height: 58)
                .overlay(
                    Text(employee.initials)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(brandBrown)
                )
            
            VStack(alignment: .leading, spacing: 5) {
                Text(employee.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.primary)
                
                Text(employee.email)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                    .lineLimit(1)
                
                Text(employee.role.uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(
                        employee.role.lowercased() == "manager" ||
                        employee.role.lowercased() == "admin"
                        ? brandBrown
                        : .gray
                    )
            }
            
            Spacer()
            
            Image(systemName: "chevron.left")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.gray.opacity(0.25))
                .rotationEffect(.degrees(180))
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(15)
        .shadow(color: Color.black.opacity(0.035), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Invitation Row

struct InvitationRow: View {
    let invitation: EmployeeInvitation
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var normalizedStatus: String {
        invitation.status
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }
    
    private var statusColor: Color {
        if normalizedStatus == "angenommen" {
            return .green
        }
        
        if normalizedStatus == "abgelehnt" || normalizedStatus == "abgebrochen" {
            return .red
        }
        
        return .orange
    }
    
    private var statusIcon: String {
        if normalizedStatus == "angenommen" {
            return "checkmark.circle.fill"
        }
        
        if normalizedStatus == "abgelehnt" || normalizedStatus == "abgebrochen" {
            return "xmark.circle.fill"
        }
        
        return "clock"
    }
    
    var body: some View {
        HStack(spacing: 15) {
            Circle()
                .fill(statusColor.opacity(0.18))
                .frame(width: 58, height: 58)
                .overlay(
                    Text(invitation.initials)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(brandBrown)
                )
            
            VStack(alignment: .leading, spacing: 5) {
                Text(invitation.email)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                
                HStack(spacing: 6) {
                    Text(invitation.role.uppercased())
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.gray)
                    
                    Text("•")
                        .foregroundColor(.gray.opacity(0.5))
                    
                    Text(invitation.status.uppercased())
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(statusColor)
                }
            }
            
            Spacer()
            
            Image(systemName: statusIcon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(statusColor.opacity(0.75))
        }
        .padding(16)
        .background(Color.white)
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(statusColor.opacity(0.18), lineWidth: 1)
        )
        .cornerRadius(15)
        .shadow(color: Color.black.opacity(0.035), radius: 8, x: 0, y: 4)
    }
}
