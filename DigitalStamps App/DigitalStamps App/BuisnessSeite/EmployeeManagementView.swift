import SwiftUI

struct EmployeeManagementView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var searchText = ""
    @State private var showInviteView = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var employees: [Employee] {
        businessStore.employees.filter { employee in
            searchText.isEmpty ||
            employee.name.localizedCaseInsensitiveContains(searchText) ||
            employee.role.localizedCaseInsensitiveContains(searchText) ||
            employee.email.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    private var invitations: [EmployeeInvitation] {
        businessStore.employeeInvitations.filter { invitation in
            searchText.isEmpty ||
            invitation.email.localizedCaseInsensitiveContains(searchText) ||
            invitation.role.localizedCaseInsensitiveContains(searchText)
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
        }
        .onAppear {
            businessStore.syncStats()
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
            
            Color.clear.frame(width: 23, height: 23)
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
                    
                    searchBar
                    
                    if employees.isEmpty && invitations.isEmpty {
                        emptyState
                    } else {
                        if !employees.isEmpty {
                            sectionTitle("AKTIVE MITARBEITER")
                            
                            VStack(spacing: 12) {
                                ForEach(employees) { employee in
                                    EmployeeRow(employee: employee)
                                        .contextMenu {
                                            Button(role: .destructive) {
                                                withAnimation(.spring()) {
                                                    businessStore.removeEmployee(employee)
                                                }
                                            } label: {
                                                Label("Mitarbeiter entfernen", systemImage: "trash")
                                            }
                                        }
                                }
                            }
                        }
                        
                        if !invitations.isEmpty {
                            sectionTitle("AUSSTEHENDE EINLADUNGEN")
                            
                            VStack(spacing: 12) {
                                ForEach(invitations) { invitation in
                                    InvitationRow(invitation: invitation)
                                        .contextMenu {
                                            Button {
                                                withAnimation(.spring()) {
                                                    businessStore.acceptInvitation(invitation)
                                                }
                                            } label: {
                                                Label("Als Mitarbeiter hinzufügen", systemImage: "checkmark.circle")
                                            }
                                            
                                            Button(role: .destructive) {
                                                withAnimation(.spring()) {
                                                    businessStore.removeEmployeeInvitation(invitation)
                                                }
                                            } label: {
                                                Label("Einladung löschen", systemImage: "trash")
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
                    Text("\(businessStore.employees.count) Mitarbeiter")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    
                    Text("\(businessStore.employeeInvitations.count) Einladung(en) ausstehend")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                }
                
                Spacer()
            }
            
            Divider()
            
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle")
                    .foregroundColor(brandBrown)
                
                Text("Admins können Mitarbeiter einladen und entfernen. Mitarbeiter erhalten später über E-Mail/Backend eine Einladung und bekommen danach Zugriff auf Scanner und Kundenliste.")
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
            
            Text("Lade Mitarbeiter per E-Mail ein. Sie erscheinen hier zunächst als ausstehende Einladung.")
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
            Text("Gesamt: \(businessStore.employees.count) aktive Mitarbeiter")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(brandBrown)
            
            if !businessStore.employeeInvitations.isEmpty {
                Text("\(businessStore.employeeInvitations.count) Einladung(en) ausstehend")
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
                    .foregroundColor(employee.role.lowercased() == "manager" || employee.role.lowercased() == "admin" ? brandBrown : .gray)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.gray.opacity(0.35))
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
    
    var body: some View {
        HStack(spacing: 15) {
            Circle()
                .fill(Color.orange.opacity(0.18))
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
                        .foregroundColor(.orange)
                }
            }
            
            Spacer()
            
            Image(systemName: "clock")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.orange.opacity(0.75))
        }
        .padding(16)
        .background(Color.white)
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(Color.orange.opacity(0.18), lineWidth: 1)
        )
        .cornerRadius(15)
        .shadow(color: Color.black.opacity(0.035), radius: 8, x: 0, y: 4)
    }
}
