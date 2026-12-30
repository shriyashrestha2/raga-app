import Foundation

/// Drives the Role Management screen's single mutation: changing a member's
/// role. Kept separate from AppState (which owns the canonical `users` list)
/// because this is purely a "submit a mutation, report success/failure"
/// concern — the caller is responsible for calling `AppState.loadAll()`
/// after a successful change so the roster refreshes everywhere in the app.
@MainActor
final class RoleManagementViewModel: ObservableObject {
    @Published var isUpdating = false
    /// The member whose row shows a spinner: only set once a change has been
    /// running long enough to need one.
    @Published private(set) var slowUpdateMemberId: String?
    @Published var errorMessage: String?

    @discardableResult
    func changeRole(memberId: String, to newRole: Role, actingUserId: String) async -> Bool {
        isUpdating = true
        errorMessage = nil
        let spinner = Task {
            try await Task.sleep(for: .milliseconds(400))
            slowUpdateMemberId = memberId
        }
        defer {
            spinner.cancel()
            slowUpdateMemberId = nil
            isUpdating = false
        }
        do {
            try await APIClient.shared.updateUserRole(memberId: memberId, newRole: newRole, actingUserId: actingUserId)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
