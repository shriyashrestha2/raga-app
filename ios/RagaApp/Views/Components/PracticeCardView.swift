import SwiftUI

struct PracticeCardView: View {
    let practice: PracticeItem
    let role: Role
    let onYes: () -> Void
    let onNo: () -> Void

    @State private var showingResponses = false

    private var total: Int { practice.rsvpYes + practice.rsvpNo }

    /// The server only includes the per-dancer breakdown when the current
    /// role is allowed to see it for this specific session (Captain always,
    /// Production only on PROPS_DAY), so its presence alone tells us whether
    /// to offer the responses list.
    private var isManagerView: Bool { practice.detail != nil }

    /// Captains run regular practices, so they don't RSVP to them. Props Days
    /// are optional for everyone, including the people who manage them.
    private var canRsvp: Bool { !isManagerView || practice.kind == .propsDay }

    private var tint: Color {
        practice.kind == .propsDay ? .purple : Color("AccentColor")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 16) {
                dateBadge
                details
            }

            if canRsvp { rsvpButtons }

            responses
        }
        .padding(Layout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var dateBadge: some View {
        VStack(spacing: 2) {
            Text(practice.date, format: .dateTime.month(.abbreviated))
                .font(.caption2.bold())
                .textCase(.uppercase)
            Text(practice.date, format: .dateTime.day())
                .font(.title2.bold())
            Text(practice.date, format: .dateTime.weekday(.abbreviated))
                .font(.caption2)
        }
        .foregroundStyle(tint)
        .frame(width: 56)
        .padding(.vertical, 10)
        .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 8) {
            if practice.kind == .propsDay {
                Text("Props Day")
                    .font(.caption.bold())
                    .foregroundStyle(.purple)
            }
            Text(practice.focus)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 4) {
                Text(practice.date.formatted(date: .omitted, time: .shortened))
                Text(practice.location)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)

            if let reminder = practice.reminder, !reminder.isEmpty {
                Text(reminder)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }
        }
    }

    private var rsvpButtons: some View {
        HStack(spacing: 12) {
            rsvpButton("Going", icon: "checkmark", isSelected: practice.myRsvp?.response == .yes, color: .green, action: onYes)
            rsvpButton("Can't go", icon: "xmark", isSelected: practice.myRsvp?.response == .no, color: Color("AccentColor"), action: onNo)
        }
    }

    private func rsvpButton(_ title: String, icon: String, isSelected: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? .white : .primary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isSelected ? color : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var countText: String {
        total > 0 ? "\(practice.rsvpYes) going · \(practice.rsvpNo) can't" : "No responses yet"
    }

    @ViewBuilder
    private var responses: some View {
        if let detail = practice.detail, !detail.isEmpty {
            DisclosureGroup(isExpanded: $showingResponses) {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(detail) { entry in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: entry.response == .yes ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundStyle(entry.response == .yes ? .green : Color("AccentColor"))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.name)
                                if let reason = entry.reason, !reason.isEmpty {
                                    Text(reason).font(.footnote).foregroundStyle(.secondary)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .font(.subheadline)
                    }
                }
                .padding(.top, 14)
            } label: {
                Text(countText).font(.subheadline).foregroundStyle(.secondary)
            }
            .tint(.secondary)
        } else {
            Text(countText).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}
