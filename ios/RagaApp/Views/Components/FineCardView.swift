import SwiftUI

struct FineCardView: View {
    let fine: FineItem
    let canManage: Bool
    var onSetStatus: (FineStatus) -> Void = { _ in }
    var onDelete: () -> Void = {}

    @State private var confirmingDelete = false

    private var amountText: String {
        let dollars = Double(fine.amountCents) / 100.0
        return dollars.formatted(.currency(code: "USD"))
    }

    private var dueDateText: String? {
        guard let dueDate = fine.dueDate, fine.status == .unpaid else { return nil }
        return "Due \(dueDate.formatted(date: .abbreviated, time: .omitted))"
    }

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(fine.status.color)
                .frame(width: 4)

            HStack(alignment: .top, spacing: 12) {
                Text(fine.user.initials)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .frame(width: 36, height: 36)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(fine.user.name)
                            .font(.subheadline.bold())
                        Spacer()
                        Text(amountText)
                            .font(.subheadline.bold())
                            .foregroundStyle(Color("AccentColor"))
                    }

                    Text(fine.reason)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 6) {
                        statusBadge
                        Text("· issued by \(fine.issuedBy.name)")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }

                    Text(fine.issuedAt, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    if let dueDateText {
                        Text(dueDateText)
                            .font(.caption2.bold())
                            .foregroundStyle(.orange)
                    }
                }

                if canManage {
                    VStack(spacing: 10) {
                        Menu {
                            ForEach(FineStatus.allCases, id: \.self) { status in
                                Button {
                                    onSetStatus(status)
                                } label: {
                                    Label(status.label, systemImage: status == fine.status ? "checkmark" : "")
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }

                        Button(role: .destructive) {
                            confirmingDelete = true
                        } label: {
                            Image(systemName: "trash")
                                .font(.body)
                                .foregroundStyle(.red)
                        }
                        .accessibilityLabel("Delete fine")
                    }
                }
            }
            .padding(14)
        }
        .cardStyle()
        .confirmationDialog("Delete this fine?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete Fine", role: .destructive, action: onDelete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("\(fine.user.name)'s \(amountText) fine will be removed for good. To keep a record, mark it Waived instead.")
        }
    }

    private var statusBadge: some View {
        Text(fine.status.label.uppercased())
            .font(.caption2.bold())
            .foregroundStyle(fine.status.color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(fine.status.color.opacity(0.14), in: Capsule())
    }
}
