import SwiftUI
import UIKit

struct CustomerListView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var searchText = ""
    
    private let brandBrown = Color(
        red: 0.45,
        green: 0.31,
        blue: 0.22
    )
    
    private var customers: [BusinessCustomer] {
        businessStore.customers.sorted {
            $0.stampsCollected > $1.stampsCollected
        }
    }
    
    private var filteredCustomers: [BusinessCustomer] {
        customers.filter { customer in
            searchText.isEmpty ||
            customer.name.localizedCaseInsensitiveContains(searchText) ||
            customer.email.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            
            // HEADER
            
            HStack {
                
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.black)
                }
                
                Spacer()
                
                Text("Kundenliste")
                    .font(.system(size: 22, weight: .bold))
                
                Spacer()
                
                Color.clear
                    .frame(width: 22, height: 22)
            }
            .padding()
            .background(Color.white)
            
            ScrollView(showsIndicators: false) {
                
                VStack(spacing: 20) {
                    
                    // SUMMARY
                    
                    VStack(spacing: 16) {
                        
                        HStack(spacing: 16) {
                            
                            statCard(
                                title: "Kunden",
                                value: "\(customers.count)",
                                icon: "person.3.fill"
                            )
                            
                            statCard(
                                title: "Stempel",
                                value: "\(totalStamps)",
                                icon: "ticket.fill"
                            )
                            
                            statCard(
                                title: "Belohnungen",
                                value: "\(totalRewards)",
                                icon: "gift.fill"
                            )
                        }
                    }
                    
                    // SEARCH
                    
                    HStack {
                        
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.gray)
                        
                        TextField(
                            "Kunden suchen...",
                            text: $searchText
                        )
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(16)
                    
                    // TOP CUSTOMERS
                    
                    VStack(alignment: .leading, spacing: 14) {
                        
                        Text("Top Stammkunden")
                            .font(.system(size: 22, weight: .bold))
                        
                        ForEach(filteredCustomers.prefix(3)) { customer in
                            
                            CustomerRow(
                                customer: customer,
                                rank: filteredCustomers.firstIndex {
                                    $0.id == customer.id
                                }
                            )
                        }
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(22)
                    
                    // ALL CUSTOMERS
                    
                    VStack(alignment: .leading, spacing: 14) {
                        
                        Text("Alle Kunden")
                            .font(.system(size: 22, weight: .bold))
                        
                        if filteredCustomers.isEmpty {
                            
                            Text("Keine Kunden gefunden")
                                .foregroundColor(.gray)
                                .padding(.vertical, 40)
                            
                        } else {
                            
                            ForEach(filteredCustomers) { customer in
                                
                                NavigationLink {
                                    
                                    CustomerDetailView(
                                        customer: customer
                                    )
                                    .environmentObject(
                                        businessStore
                                    )
                                    .environmentObject(
                                        authVM
                                    )
                                    
                                } label: {
                                    
                                    CustomerRow(
                                        customer: customer,
                                        rank: nil
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(22)
                }
                .padding()
            }
            .background(Color(.systemGray6))
        }
        .navigationBarHidden(true)
    }
    
    // TOTALS
    
    private var totalStamps: Int {
        customers.reduce(0) {
            $0 + $1.stampsCollected
        }
    }
    
    private var totalRewards: Int {
        customers.reduce(0) {
            $0 + $1.rewardsRedeemed
        }
    }
    
    // STAT CARD
    
    private func statCard(
        title: String,
        value: String,
        icon: String
    ) -> some View {
        
        VStack(spacing: 10) {
            
            Image(systemName: icon)
                .font(.system(size: 22))
                .foregroundColor(brandBrown)
            
            Text(value)
                .font(.system(size: 22, weight: .bold))
            
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            brandBrown.opacity(0.08)
        )
        .cornerRadius(18)
    }
}

// ========================================
// CUSTOMER ROW
// ========================================

struct CustomerRow: View {
    
    let customer: BusinessCustomer
    let rank: Int?
    
    private let brandBrown = Color(
        red: 0.45,
        green: 0.31,
        blue: 0.22
    )
    
    var body: some View {
        
        HStack(spacing: 14) {
            
            Circle()
                .fill(
                    brandBrown.opacity(0.15)
                )
                .frame(width: 56, height: 56)
                .overlay(
                    Text(customer.initials)
                        .font(
                            .system(
                                size: 17,
                                weight: .bold
                            )
                        )
                        .foregroundColor(brandBrown)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                
                HStack {
                    
                    Text(customer.name)
                        .font(
                            .system(
                                size: 16,
                                weight: .bold
                            )
                        )
                    
                    if let rank {
                        
                        Text("#\(rank + 1)")
                            .font(
                                .system(
                                    size: 10,
                                    weight: .bold
                                )
                            )
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(rankColor(rank))
                            .cornerRadius(10)
                    }
                }
                
                Text(customer.email)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                
                Text(customerStatus)
                    .font(
                        .system(
                            size: 12,
                            weight: .semibold
                        )
                    )
                    .foregroundColor(brandBrown)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                
                Text("\(customer.stampsCollected)")
                    .font(
                        .system(
                            size: 24,
                            weight: .bold
                        )
                    )
                
                Text("Stempel")
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
            }
        }
        .padding()
        .background(
            Color(.systemGray6)
        )
        .cornerRadius(18)
    }
    
    private var customerStatus: String {
        
        if customer.stampsCollected >= 20 {
            return "VIP Stammkunde"
        }
        
        if customer.stampsCollected >= 10 {
            return "Stammkunde"
        }
        
        if customer.stampsCollected >= 5 {
            return "Aktiver Kunde"
        }
        
        return "Neuer Kunde"
    }
    
    private func rankColor(
        _ rank: Int
    ) -> Color {
        
        if rank == 0 {
            return .yellow
        }
        
        if rank == 1 {
            return .gray
        }
        
        return .orange
    }
}

// ========================================
// CUSTOMER DETAIL
// ========================================

struct CustomerDetailView: View {
    
    let customer: BusinessCustomer
    
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    
    private let brandBrown = Color(
        red: 0.45,
        green: 0.31,
        blue: 0.22
    )
    
    var body: some View {
        
        ScrollView {
            
            VStack(spacing: 20) {
                
                // PROFILE
                
                VStack(spacing: 14) {
                    
                    Circle()
                        .fill(
                            brandBrown.opacity(0.15)
                        )
                        .frame(width: 90, height: 90)
                        .overlay(
                            Text(customer.initials)
                                .font(
                                    .system(
                                        size: 30,
                                        weight: .bold
                                    )
                                )
                                .foregroundColor(brandBrown)
                        )
                    
                    Text(customer.name)
                        .font(
                            .system(
                                size: 28,
                                weight: .bold
                            )
                        )
                    
                    Text(customer.email)
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.white)
                .cornerRadius(24)
                
                // STATS
                
                VStack(spacing: 14) {
                    
                    detailRow(
                        "Stempel gesammelt",
                        "\(customer.stampsCollected)"
                    )
                    
                    detailRow(
                        "Belohnungen eingelöst",
                        "\(customer.rewardsRedeemed)"
                    )
                    
                    detailRow(
                        "Kundenstatus",
                        customerStatus
                    )
                }
                .padding()
                .background(Color.white)
                .cornerRadius(22)
            }
            .padding()
        }
        .background(Color(.systemGray6))
        .navigationTitle(customer.name)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private var customerStatus: String {
        
        if customer.stampsCollected >= 20 {
            return "VIP Stammkunde"
        }
        
        if customer.stampsCollected >= 10 {
            return "Stammkunde"
        }
        
        if customer.stampsCollected >= 5 {
            return "Aktiver Kunde"
        }
        
        return "Neuer Kunde"
    }
    
    private func detailRow(
        _ title: String,
        _ value: String
    ) -> some View {
        
        HStack {
            
            Text(title)
                .foregroundColor(.gray)
            
            Spacer()
            
            Text(value)
                .fontWeight(.bold)
        }
    }
}
