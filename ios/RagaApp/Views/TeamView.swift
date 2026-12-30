import SwiftUI

/// Role-filtered menu of destinations. Each row is gated by
/// `appState.capabilities` (server-resolved, never a client-side guess) and by
/// FeatureFlags; rows that aren't available simply don't render.
struct TeamView: View {
    @EnvironmentObject private var appState: AppState
    /// Owned here and loaded with the menu, so Finance opens with its numbers
    /// already in place instead of flashing $0.00 and a blank quota list.
    @StateObject private var funds = FundsViewModel()
    @StateObject private var quotas = QuotasViewModel()

    private var showsProduction: Bool {
        guard FeatureFlags.propsCostumes, let mode = appState.capabilities?.propsCostumes.mode else { return false }
        return mode != "NONE"
    }

    private var showsCompApplications: Bool {
        FeatureFlags.compApplications && appState.capabilities?.compApplications.canAccess == true
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Operations") { operationsRows }
                if FeatureFlags.finance {
                    Section("Finance") {
                        NavigationLink {
                            FinanceTabView(funds: funds, quotas: quotas)
                                .navigationTitle("Finance")
                                .navigationBarTitleDisplayMode(.inline)
                                .background(Color("AppBackground"))
                        } label: {
                            MenuRow(icon: "dollarsign.circle.fill", title: "Finance", subtitle: "Fundraising, quotas and fines")
                        }
                    }
                }
                if showsProduction {
                    Section("Production") {
                        NavigationLink {
                            PropsCostumesView()
                        } label: {
                            MenuRow(icon: "tshirt.fill", title: "Props & Costumes", subtitle: "Tasks, sizing and rentals")
                        }
                    }
                }
                if showsCompApplications || FeatureFlags.competitionDashboard {
                    Section("Logistics") { logisticsRows }
                }
                Section("Team") { teamRows }
            }
            .listRowSpacing(12)
        }
        .task(id: appState.capabilities?.fundraising.canViewAny) {
            guard FeatureFlags.finance, let userId = appState.currentUserId,
                  let canViewFunds = appState.capabilities?.fundraising.canViewAny else { return }
            await quotas.load(userId: userId)
            if canViewFunds { await funds.load(userId: userId) }
        }
    }

    @ViewBuilder
    private var operationsRows: some View {
        NavigationLink {
            PracticeAttendanceView()
        } label: {
            MenuRow(icon: "checklist", title: "Attendance", subtitle: "Who was at each practice")
        }

        if FeatureFlags.practicePlanner && appState.capabilities?.practicePlanner.canAccess == true {
            NavigationLink {
                PracticePlannerView()
            } label: {
                MenuRow(icon: "calendar.badge.clock", title: "Practice Planner", subtitle: "Agendas and timelines")
            }
        }
    }

    @ViewBuilder
    private var logisticsRows: some View {
        if showsCompApplications {
            NavigationLink {
                CompApplicationsView()
            } label: {
                MenuRow(icon: "doc.text.magnifyingglass", title: "Comp Applications", subtitle: "Packets and deadlines")
            }
        }
        if FeatureFlags.competitionDashboard {
            NavigationLink {
                CompetitionDashboardView()
            } label: {
                MenuRow(icon: "trophy.fill", title: "Competitions", subtitle: "Schedules and planning")
            }
        }
    }

    @ViewBuilder
    private var teamRows: some View {
        NavigationLink {
            TeamRosterView()
        } label: {
            MenuRow(icon: "person.3.fill", title: "Team Roster", subtitle: "Team info and members")
        }

        if appState.capabilities?.roleManagement.canAccess == true {
            NavigationLink {
                RoleManagementView()
            } label: {
                MenuRow(icon: "person.badge.key.fill", title: "Role Management", subtitle: "Assign member roles")
            }
        }
    }
}

private struct MenuRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .foregroundStyle(Color("AccentColor"))
                .frame(width: 40, height: 40)
                .background(Color("AccentColor").opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
    }
}
