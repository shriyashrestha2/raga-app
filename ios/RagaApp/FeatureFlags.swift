/// Which features the team can see. Set one to `false` to hide it
/// from the app without deleting its code.
/// Always on: Roundup, Practice, Attendance, Team Roster, Role Management.
enum FeatureFlags {
    static let chat = true
    static let videos = true
    static let aiAssistant = false
    static let practicePlanner = true
    static let finance = true
    static let propsCostumes = true
    static let compApplications = true
    static let competitionDashboard = true
}
