#if DEBUG
import Foundation

/// Filming mode, for debug builds only: launch with `-demo` (the DemoUITests
/// do) while `npm run demo` is running in backend/. The app starts logged in
/// as a made-up captain, reads the fake demo database, and never shows a
/// notification prompt or banner.
enum DemoMode {
    static let isOn = ProcessInfo.processInfo.arguments.contains("-demo")
    static let baseURL = URL(string: "http://localhost:4100")!
    static let userId = "demo-anika"
    static let season = "Spring 2027"
    /// New sessions start at 7:00 PM rather than whatever minute it is now.
    static var newSessionDate: Date {
        Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: Date()) ?? Date()
    }
}
#endif
