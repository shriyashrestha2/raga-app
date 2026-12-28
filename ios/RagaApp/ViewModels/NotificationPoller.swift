import Foundation

/// App-wide watcher for "new since last check" content, independent of
/// which tab is on screen — unlike ChatView's own polling loop (which only
/// runs while Chat is visible), this keeps running for as long as the app
/// process is alive so a chat message, board reminder/announcement, or
/// video upload fires a notification no matter what the user is looking at.
///
/// There's no push/APNs infrastructure here, so this is the substitute:
/// poll, diff against what was seen last time, and fire a local
/// notification (via LocalNotificationService) for anything new that
/// wasn't authored by the current user.
@MainActor
final class NotificationPoller {
    /// nil until that feed's first successful fetch, which only establishes a
    /// baseline — otherwise logging in (or switching profiles) would fire a
    /// notification for every pre-existing item at once. Tracked per feed so
    /// one that fails its first poll (e.g. launched offline) still gets its
    /// own baseline when it recovers.
    private var seenChatMessageIds: Set<String>?
    private var seenReminderIds: Set<String>?
    private var seenUpdateIds: Set<String>?
    private var seenVideoIds: Set<String>?
    private var pollTask: Task<Void, Never>?

    private let pollInterval: Duration = .seconds(6)

    func start(userId: String) {
        stop()
        seenChatMessageIds = nil
        seenReminderIds = nil
        seenUpdateIds = nil
        seenVideoIds = nil
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.poll(userId: userId)
                try? await Task.sleep(for: self?.pollInterval ?? .seconds(6))
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
    }

    private func poll(userId: String) async {
        async let chatResult = FeatureFlags.chat ? try? APIClient.shared.fetchChatMessages(userId: userId) : nil
        async let remindersResult = try? APIClient.shared.fetchReminders(category: nil, userId: userId)
        async let updatesResult = try? APIClient.shared.fetchUpdates(userId: userId)
        async let videosResult = FeatureFlags.videos ? try? APIClient.shared.fetchVideos(set: "All", userId: userId) : nil

        let (chat, reminders, updates, videos) = await (chatResult, remindersResult, updatesResult, videosResult)

        // stop()/start() may have run while these were in flight; don't let a
        // previous user's results seed the new user's baseline.
        guard !Task.isCancelled else { return }

        if let chat { handleChat(chat, userId: userId) }
        if let reminders { handleReminders(reminders, userId: userId) }
        if let updates { handleUpdates(updates, userId: userId) }
        if let videos { handleVideos(videos, userId: userId) }
    }

    private func handleChat(_ messages: [ChatMessageItem], userId: String) {
        let previouslySeen = seenChatMessageIds
        seenChatMessageIds = Set(messages.map(\.id))
        guard let previouslySeen else { return }
        for message in messages where !previouslySeen.contains(message.id) && message.author.id != userId {
            let preview = message.content.isEmpty
                ? (message.attachments.isEmpty ? "" : "Sent \(message.attachments.count == 1 ? "an attachment" : "\(message.attachments.count) attachments")")
                : message.content
            LocalNotificationService.shared.notify(title: "\(message.author.name) in Chat", body: preview)
        }
    }

    private func handleReminders(_ reminders: [ReminderItem], userId: String) {
        let previouslySeen = seenReminderIds
        seenReminderIds = Set(reminders.map(\.id))
        guard let previouslySeen else { return }
        for reminder in reminders where !previouslySeen.contains(reminder.id) && reminder.createdBy.id != userId {
            LocalNotificationService.shared.notify(
                title: "New \(reminder.type.label) from \(reminder.createdBy.name)",
                body: reminder.title
            )
        }
    }

    private func handleUpdates(_ updates: [UpdateItem], userId: String) {
        let previouslySeen = seenUpdateIds
        seenUpdateIds = Set(updates.map(\.id))
        guard let previouslySeen else { return }
        for update in updates where !previouslySeen.contains(update.id) && update.author.id != userId {
            LocalNotificationService.shared.notify(
                title: "\(update.tag.label) from \(update.author.name)",
                body: update.content
            )
        }
    }

    private func handleVideos(_ videos: [VideoItem], userId: String) {
        let previouslySeen = seenVideoIds
        seenVideoIds = Set(videos.map(\.id))
        guard let previouslySeen else { return }
        for video in videos where !previouslySeen.contains(video.id) && video.uploadedBy.id != userId {
            LocalNotificationService.shared.notify(
                title: "New video from \(video.uploadedBy.name)",
                body: video.title
            )
        }
    }
}
