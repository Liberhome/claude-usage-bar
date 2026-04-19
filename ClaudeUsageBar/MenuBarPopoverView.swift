import SwiftUI

struct MenuBarPopoverView: View {
    @EnvironmentObject var service: UsageService

    var body: some View {
        Group {
            if service.needsLogin {
                loginPrompt
            } else if let data = service.data {
                dataView(data)
            } else {
                loadingView
            }
        }
        .frame(width: 300)
        .padding(16)
    }

    private var loadingView: some View {
        HStack(spacing: 10) {
            ProgressView().scaleEffect(0.8)
            Text("Loading usage data...")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
    }

    private var loginPrompt: some View {
        VStack(spacing: 10) {
            Image(systemName: "person.crop.circle.badge.exclamationmark")
                .font(.largeTitle)
                .foregroundColor(.orange)
            Text("Login Required")
                .font(.headline)
            Text("Log in to Claude.ai to view usage data.")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .font(.subheadline)
            Button("Open Login Window") {
                NotificationCenter.default.post(name: .showLoginWindow, object: service.webView)
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    private func dataView(_ data: UsageData) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Claude Usage")
                    .font(.headline)
                Spacer()
                Text(data.lastUpdated, style: .relative)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Divider()

            UsageSectionView(title: "Current Session") {
                UsageRowView(
                    label: "Session",
                    value: data.sessionPercent,
                    subtitle: data.sessionResetsIn.isEmpty ? nil : "Resets in \(data.sessionResetsIn)"
                )
            }

            Divider()

            UsageSectionView(title: "Weekly Limits") {
                UsageRowView(label: "All models", value: data.weeklyAllModels)
                UsageRowView(label: "Sonnet only", value: data.weeklySonnet)
                UsageRowView(label: "Claude Design", value: data.weeklyClaudeDesign)
            }

            Divider()

            UsageSectionView(title: "Daily Routine Runs") {
                HStack {
                    Text("Used").foregroundColor(.secondary)
                    Spacer()
                    Text("\(data.routineRunsUsed) / \(data.routineRunsMax)")
                        .fontWeight(.medium)
                }
            }

            Divider()

            UsageSectionView(title: "Extra Usage") {
                HStack {
                    Text("Spent").foregroundColor(.secondary)
                    Spacer()
                    Text(String(format: "$%.2f", data.extraSpent))
                }
                HStack {
                    Text("Balance").foregroundColor(.secondary)
                    Spacer()
                    Text(String(format: "$%.2f", data.extraBalance))
                }
            }

            Divider()

            HStack {
                Button("Refresh") { service.fetch() }
                    .buttonStyle(.plain)
                    .foregroundColor(.accentColor)
                Spacer()
                Button("Open Claude.ai") {
                    NSWorkspace.shared.open(URL(string: "https://claude.ai/settings/usage")!)
                }
                .buttonStyle(.plain)
                .foregroundColor(.accentColor)
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
                    .buttonStyle(.plain)
                    .foregroundColor(.secondary)
            }
            .font(.caption)
        }
    }
}

struct UsageSectionView<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .kerning(0.5)
            content()
        }
    }
}

struct UsageRowView: View {
    let label: String
    let value: Int
    var subtitle: String? = nil

    private var barColor: Color { .usageColor(for: value) }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label).foregroundColor(.secondary)
                Spacer()
                Text("\(value)%").fontWeight(.medium)
            }
            .font(.subheadline)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2).fill(Color.gray.opacity(0.2))
                    RoundedRectangle(cornerRadius: 2)
                        .fill(barColor)
                        .frame(width: geo.size.width * CGFloat(min(value, 100)) / 100)
                }
            }
            .frame(height: 4)
            if let subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}
