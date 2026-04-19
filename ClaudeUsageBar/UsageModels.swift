import Foundation
import SwiftUI

struct UsageData {
    var sessionPercent: Int = 0
    var sessionResetsIn: String = ""
    var weeklyAllModels: Int = 0
    var weeklySonnet: Int = 0
    var weeklyClaudeDesign: Int = 0
    var routineRunsUsed: Int = 0
    var routineRunsMax: Int = 15
    var extraSpent: Double = 0
    var extraBalance: Double = 0
    var lastUpdated: Date = .now
}

extension Color {
    static func usageColor(for percent: Int) -> Color {
        if percent < 50 { return .green }
        if percent < 80 { return .orange }
        return .red
    }
}

extension Notification.Name {
    static let showLoginWindow = Notification.Name("showLoginWindow")
    static let closeLoginWindow = Notification.Name("closeLoginWindow")
}
