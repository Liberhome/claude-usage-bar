import SwiftUI

@main
struct ClaudeUsageBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var usageService = UsageService()

    var body: some Scene {
        MenuBarExtra {
            MenuBarPopoverView()
                .environmentObject(usageService)
        } label: {
            HStack(spacing: 3) {
                Image(systemName: "bolt.fill")
                    .imageScale(.small)
                Text(usageService.data != nil ? "\(usageService.sessionPercent)%" : "—")
                    .monospacedDigit()
            }
            .foregroundColor(usageService.usageColor)
        }
        .menuBarExtraStyle(.window)

        Settings { EmptyView() }
    }
}
