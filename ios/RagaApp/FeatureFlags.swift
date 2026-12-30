/// Which features the team can see. Set one to `false` to hide it
/// from the app without deleting its code.
/// Always on: Roundup, Practice, Attendance, Team Roster, Role Management.
enum FeatureFlags {
    static let chat = false
    static let videos = false
    static let aiAssistant = false
    static let practicePlanner = false
    static let finance = true
    static let propsCostumes = false
    static let compApplications = false
    static let competitionDashboard = false
}
