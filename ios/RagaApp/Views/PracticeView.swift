import SwiftUI

struct PracticeView: View {
    @EnvironmentObject private var appState: AppState
    @State private var decliningPracticeId: String?
    @State private var reason: String = ""
    @State private var showingNewPractice = false
    @State private var editingPractice: PracticeItem?

    private var canCreatePractice: Bool { appState.capabilities?.practices.canCreatePractice == true }
    private var canCreatePropsDay: Bool { appState.capabilities?.practices.canCreatePropsDay == true }

    /// Today's sessions count as upcoming all day, so one doesn't jump to
    /// "Past" the moment it starts.
    private var startOfToday: Date { Calendar.current.startOfDay(for: Date()) }

    private var upcoming: [PracticeItem] {
        appState.practices.filter { $0.date >= startOfToday }.sorted { $0.date < $1.date }
    }

    private var past: [PracticeItem] {
        appState.practices.filter { $0.date < startOfToday }.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: Layout.cardSpacing) {
                upcomingHeader
                if upcoming.isEmpty && !appState.isLoading {
                    EmptyStateView(
                        icon: "calendar",
                        title: "No upcoming practices",
                        message: canCreatePractice || canCreatePropsDay
                            ? "Tap + to schedule the next one."
                            : "New sessions will show up here once they're scheduled."
                    )
                }
                ForEach(upcoming) { card(for: $0) }

                if !past.isEmpty {
                    Text("Past")
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, Layout.sectionSpacing - Layout.cardSpacing)
                    ForEach(past) { card(for: $0) }
                }
            }
            .padding(Layout.screenPadding)
        }
        .refreshable { await appState.loadPractices() }
        .sheet(isPresented: Binding(
            get: { decliningPracticeId != nil },
            set: { if !$0 { decliningPracticeId = nil } }
        )) {
            RsvpReasonSheet(reason: $reason) {
                guard let id = decliningPracticeId else { return }
                Task {
                    await appState.submitRsvp(practiceId: id, response: .no, reason: reason)
                    decliningPracticeId = nil
                }
            }
        }
        .sheet(item: $editingPractice) { practice in
            NewPracticeSheet(existing: practice, canCreatePractice: canCreatePractice, canCreatePropsDay: canCreatePropsDay) { date, location, focus, reminder, _ in
                Task { await appState.updatePractice(id: practice.id, date: date, location: location, focus: focus, reminder: reminder) }
            }
        }
        .sheet(isPresented: $showingNewPractice) {
            NewPracticeSheet(canCreatePractice: canCreatePractice, canCreatePropsDay: canCreatePropsDay) { date, location, focus, reminder, kind in
                Task { await appState.createPractice(date: date, location: location, focus: focus, reminder: reminder, kind: kind) }
            }
        }
    }

    private func card(for practice: PracticeItem) -> some View {
        PracticeCardView(
            practice: practice,
            role: appState.role,
            onYes: {
                Task { await appState.submitRsvp(practiceId: practice.id, response: .yes, reason: nil) }
            },
            onNo: {
                reason = ""
                decliningPracticeId = practice.id
            },
            onEdit: { editingPractice = practice },
            onDelete: { Task { await appState.deletePractice(id: practice.id) } }
        )
    }

    /// This tab has no NavigationStack/toolbar of its own (see RootView.swift),
    /// so the "+" sits inline with the section title.
    private var upcomingHeader: some View {
        HStack {
            Text("Upcoming").font(.title3.bold())
            Spacer()
            if canCreatePractice || canCreatePropsDay {
                Button {
                    showingNewPractice = true
                } label: {
                    Image(systemName: "plus")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color("AccentColor"), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("New session")
            }
        }
        .frame(minHeight: 36)
    }
}

struct RsvpReasonSheet: View {
    @Binding var reason: String
    let onSubmit: () -> Void
    @Environment(\.dismiss) private var dismiss

    private var isValid: Bool { !reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("e.g. Family commitment, exam conflict…", text: $reason, axis: .vertical)
                        .lineLimit(3...6)
                } header: {
                    Text("Why can't you make it?")
                } footer: {
                    Text("A short reason is required so captains can plan around absences.")
                }
            }
            .navigationTitle("Decline Practice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        onSubmit()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .disabled(!isValid)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

/// Session form shared by both kinds, for creating and (with `existing`)
/// editing; a session's kind is fixed once created. Captains (who can create either)
/// get a kind picker; Production (Props Day only) skips straight to a
/// Props-Day-labeled form with no picker — mirrors NewFineEntrySheet/
/// NewVideoSheet's "sheet takes an onCreate closure" convention.
struct NewPracticeSheet: View {
    var existing: PracticeItem? = nil
    let canCreatePractice: Bool
    let canCreatePropsDay: Bool
    let onCreate: (_ date: Date, _ location: String, _ focus: String, _ reminder: String?, _ kind: PracticeKind) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var kind: PracticeKind = .practice
    @State private var date: Date = Date()
    @State private var location: String = ""
    @State private var focus: String = ""
    @State private var reminder: String = ""

    private var showsKindPicker: Bool { existing == nil && canCreatePractice && canCreatePropsDay }

    private var sheetTitle: String {
        if let existing { return "Edit \(existing.kind.label)" }
        if showsKindPicker { return "New Session" }
        return canCreatePropsDay ? "New Props Day" : "New Practice"
    }

    private var isValid: Bool {
        !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !focus.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                if showsKindPicker {
                    Section {
                        Picker("Type", selection: $kind) {
                            ForEach(PracticeKind.allCases, id: \.self) { k in
                                Label(k.label, systemImage: k.symbol).tag(k)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }

                Section("Date & Time") {
                    DatePicker("Date", selection: $date)
                }

                Section("Location") {
                    TextField("e.g. Livingston Rec Center, Studio B", text: $location)
                }

                Section(kind == .propsDay ? "What's the plan?" : "Focus") {
                    TextField(kind == .propsDay ? "e.g. Prep costumes for showcase" : "e.g. Set 3 Formation Drill", text: $focus)
                }

                Section {
                    TextField("e.g. Boys wear black, girls wear white kurta", text: $reminder, axis: .vertical)
                        .lineLimit(2...4)
                } header: {
                    Text("Reminder (optional)")
                }
            }
            .navigationTitle(sheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        onCreate(date, location.trimmingCharacters(in: .whitespacesAndNewlines), focus.trimmingCharacters(in: .whitespacesAndNewlines), reminder.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : reminder, kind)
                        dismiss()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .disabled(!isValid)
                }
            }
        }
        .onAppear {
            if let existing {
                kind = existing.kind
                date = existing.date
                location = existing.location
                focus = existing.focus
                reminder = existing.reminder ?? ""
            } else {
                if !canCreatePractice && canCreatePropsDay { kind = .propsDay }
                #if DEBUG
                if DemoMode.isOn { date = DemoMode.newSessionDate }
                #endif
            }
        }
        .presentationDetents([.medium, .large])
    }
}
