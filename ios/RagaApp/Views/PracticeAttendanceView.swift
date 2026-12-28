import SwiftUI

/// Team → Attendance. Captains get the full mark/track dashboard
/// (`PracticeAttendanceDashboardView`); everyone else gets a read-only
/// history of their own present/late/absent status per practice
/// (`PracticeAttendanceListView`).
struct PracticeAttendanceView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        if appState.capabilities?.practiceAttendance.canManageAny == true {
            PracticeAttendanceDashboardView()
        } else {
            PracticeAttendanceListView()
        }
    }
}

// MARK: - Captain dashboard

private enum StatusFilter: Hashable {
    case all
    case status(AttendanceStatus)
    case unmarked

    var label: String {
        switch self {
        case .all: return "All"
        case .unmarked: return "Unmarked"
        case .status(let s): return s.label
        }
    }
}

struct PracticeAttendanceDashboardView: View {
    @EnvironmentObject private var appState: AppState

    @State private var selectedPracticeId: String?
    @State private var records: [PracticeAttendanceRecord] = []
    @State private var isLoading = false
    @State private var search = ""
    @State private var filter: StatusFilter = .all
    @State private var confirmingMarkAll = false

    private var sortedPractices: [PracticeItem] {
        appState.practices.sorted { $0.date < $1.date }
    }

    private var selectedPractice: PracticeItem? {
        sortedPractices.first { $0.id == selectedPracticeId }
    }

    private var present: Int { records.filter { $0.status == .present }.count }
    private var absent: Int { records.filter { $0.status == .absent }.count }
    private var late: Int { records.filter { $0.status == .late }.count }
    private var marked: Int { records.filter { $0.status != nil }.count }
    private var unmarked: Int { records.count - marked }
    private var visibleRecords: [PracticeAttendanceRecord] {
        records.filter { record in
            let matchesFilter: Bool
            switch filter {
            case .all: matchesFilter = true
            case .unmarked: matchesFilter = record.status == nil
            case .status(let s): matchesFilter = record.status == s
            }
            guard matchesFilter else { return false }
            guard !search.trimmingCharacters(in: .whitespaces).isEmpty else { return true }
            return record.name.localizedCaseInsensitiveContains(search)
                || record.role.label.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if sortedPractices.isEmpty {
                Spacer()
                EmptyStateView(icon: "checklist", title: "No practices yet", message: "Attendance shows up here once practices are scheduled.")
                    .padding(16)
                Spacer()
            } else {
                ScrollView {
                    header
                        .padding(.horizontal, Layout.screenPadding)
                        .padding(.top, Layout.screenPadding)

                    LazyVStack(spacing: 12) {
                        if visibleRecords.isEmpty && !isLoading {
                            Text("No people match this filter.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.top, 32)
                        } else {
                            ForEach(visibleRecords) { record in
                                PracticeAttendanceRowView(record: record) {
                                    Task { await cycleStatus(record) }
                                }
                            }
                        }
                    }
                    .padding(Layout.screenPadding)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color("AppBackground"))
        .navigationTitle("Attendance")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if selectedPracticeId == nil { selectedPracticeId = defaultPracticeId }
            await loadRecords()
        }
        .onChange(of: selectedPracticeId) { _, _ in
            // Clear first so the previous session's statuses can't be tapped
            // and saved against the newly selected one while it loads.
            records = []
            Task { await loadRecords() }
        }
        .onChange(of: appState.practices.count) { _, _ in
            if selectedPracticeId == nil { selectedPracticeId = defaultPracticeId }
        }
        .confirmationDialog(
            "Mark everyone present?",
            isPresented: $confirmingMarkAll,
            titleVisibility: .visible
        ) {
            Button("Mark All Present", role: .destructive) { Task { await markAll(.present) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This replaces the \(absent + late) absent/late mark\(absent + late == 1 ? "" : "s") already recorded for this session.")
        }
        .refreshable { await loadRecords() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 20) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(sortedPractices) { practice in
                            SessionTabView(
                                label: sessionLabel(for: practice.date),
                                isSelected: practice.id == selectedPracticeId
                            ) {
                                selectedPracticeId = practice.id
                            }
                            .id(practice.id)
                        }
                    }
                }
                // The default is the most recent session, which sits
                // off-screen once there are more than a few.
                .onChange(of: selectedPracticeId, initial: true) { _, id in
                    guard let id else { return }
                    withAnimation { proxy.scrollTo(id, anchor: .center) }
                }
            }

            statsCard

            searchField

            filterPills

            HStack {
                Text("Members").font(.title3.bold())
                Spacer()
                Button("Mark All Present") {
                    if absent + late > 0 {
                        confirmingMarkAll = true
                    } else {
                        Task { await markAll(.present) }
                    }
                }
                .font(.subheadline.weight(.semibold))
                .disabled(selectedPracticeId == nil || records.isEmpty)
            }
            .padding(.top, 4)
        }
    }

    private var statsCard: some View {
        HStack(spacing: 0) {
            statTile(label: "Present", value: present, color: .green)
            statTile(label: "Absent", value: absent, color: Color("AccentColor"))
            statTile(label: "Late", value: late, color: .orange)
            statTile(label: "Unmarked", value: unmarked, color: .secondary)
        }
        .padding(.vertical, Layout.cardPadding)
        .cardStyle()
    }

    private func statTile(label: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)").font(.title2.bold()).foregroundStyle(color)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search people...", text: $search)
        }
        .font(.subheadline)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .cardStyle()
    }

    private var filterPills: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                filterPill(.all, count: records.count)
                filterPill(.status(.present), count: present)
                filterPill(.status(.absent), count: absent)
                filterPill(.status(.late), count: late)
                filterPill(.unmarked, count: unmarked)
            }
        }
    }

    private func filterPill(_ f: StatusFilter, count: Int) -> some View {
        let isActive = filter == f
        let color: Color = {
            switch f {
            case .all: return .primary
            case .unmarked: return .secondary
            case .status(.present): return .green
            case .status(.absent): return Color("AccentColor")
            case .status(.late): return .orange
            case .status(.excused): return .blue
            }
        }()
        return Button {
            filter = f
        } label: {
            Text("\(f.label) (\(count))")
                .font(.caption.bold())
                .foregroundStyle(isActive ? .white : color)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isActive ? color : Color.clear, in: Capsule())
                .overlay(Capsule().strokeBorder(isActive ? Color.clear : Color(.separator), lineWidth: 1))
        }
    }

    private var defaultPracticeId: String? {
        let now = Date()
        if let closestPast = sortedPractices.last(where: { $0.date <= now }) {
            return closestPast.id
        }
        return sortedPractices.first?.id
    }

    private func sessionLabel(for date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "Today" }
        if Calendar.current.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    private func loadRecords() async {
        guard let practiceId = selectedPracticeId, let userId = appState.currentUserId else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await APIClient.shared.fetchPracticeAttendance(practiceId: practiceId, userId: userId)
            // Another session may have been picked while this was in flight.
            guard practiceId == selectedPracticeId else { return }
            records = result.records
        } catch {
            report(error)
        }
    }

    private func cycleStatus(_ record: PracticeAttendanceRecord) async {
        guard let practiceId = selectedPracticeId, let userId = appState.currentUserId else { return }
        // Late wraps back to Present: the server has no "unmark", so stopping
        // there would leave a mis-tap impossible to correct.
        let next: AttendanceStatus
        switch record.status {
        case .present: next = .absent
        case .absent: next = .late
        case .late, .excused, nil: next = .present
        }
        do {
            try await APIClient.shared.markPracticeAttendance(practiceId: practiceId, targetUserId: record.userId, status: next, userId: userId)
        } catch {
            report(error)
        }
        await loadRecords()
    }

    private func markAll(_ status: AttendanceStatus) async {
        guard let practiceId = selectedPracticeId, let userId = appState.currentUserId else { return }
        do {
            try await APIClient.shared.markAllPracticeAttendance(practiceId: practiceId, status: status, userId: userId)
        } catch {
            report(error)
        }
        await loadRecords()
    }

    /// Surfaces through RootView's app-wide alert. Leaving the screen cancels
    /// in-flight loads, which isn't something to alert about.
    private func report(_ error: Error) {
        if error is CancellationError || (error as? URLError)?.code == .cancelled { return }
        appState.errorMessage = error.localizedDescription
    }
}

private struct SessionTabView: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.caption.bold())
                .foregroundStyle(isSelected ? .white : .secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color("AccentColor") : Color(.tertiarySystemFill), in: Capsule())
        }
    }
}

private struct PracticeAttendanceRowView: View {
    let record: PracticeAttendanceRecord
    let onTap: () -> Void

    private var statusColor: Color {
        switch record.status {
        case .present: return .green
        case .late: return .orange
        case .excused: return .blue
        case .absent: return Color("AccentColor")
        case nil: return .secondary
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(record.initials)
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .frame(width: 40, height: 40)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(record.name).font(.subheadline.bold())
                Text(record.role.label).font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()

            Button(action: onTap) {
                Text(record.status?.label ?? "Mark")
                    .font(.caption2.bold())
                    .foregroundStyle(record.status == nil ? Color.secondary : Color.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(record.status == nil ? Color(.tertiarySystemFill) : statusColor, in: Capsule())
            }
        }
        .padding(14)
        .cardStyle()
    }
}

// MARK: - Non-captain: read-only list of practices with own status

struct PracticeAttendanceListView: View {
    @EnvironmentObject private var appState: AppState

    private var sortedPractices: [PracticeItem] {
        appState.practices.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if sortedPractices.isEmpty {
                    EmptyStateView(icon: "checklist", title: "No practices yet", message: "Your attendance will show up here once practices are scheduled.")
                        .padding(.top, 40)
                } else {
                    ForEach(sortedPractices) { practice in
                        PracticeAttendanceHistoryRow(practice: practice)
                    }
                }
            }
            .padding(Layout.screenPadding)
        }
        .background(Color("AppBackground"))
        .navigationTitle("Attendance")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await appState.loadPractices() }
    }
}

private struct PracticeAttendanceHistoryRow: View {
    let practice: PracticeItem

    private var statusColor: Color {
        switch practice.myAttendance {
        case .present: return .green
        case .late: return .orange
        case .excused: return .blue
        case .absent: return Color("AccentColor")
        case nil: return .secondary
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 2) {
                Text(practice.date, format: .dateTime.day())
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                Text(practice.date, format: .dateTime.weekday(.abbreviated))
                    .font(.caption2.bold())
                    .foregroundStyle(.white.opacity(0.75))
            }
            .frame(width: 56)
            .frame(maxHeight: .infinity)
            .background(Color("AccentColor"))

            VStack(alignment: .leading, spacing: 3) {
                Text(practice.focus).font(.subheadline.bold())
                Label(practice.location, systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Spacer(minLength: 8)

            Text(practice.myAttendance?.label ?? "Not marked")
                .font(.caption2.bold())
                .foregroundStyle(practice.myAttendance == nil ? Color.secondary : Color.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(practice.myAttendance == nil ? Color(.tertiarySystemFill) : statusColor, in: Capsule())
                .padding(.trailing, 12)
        }
        .frame(minHeight: 64)
        .cardStyle()
    }
}
