import SwiftUI

@MainActor
private func makeService(for account: Account) -> UsageService {
    // Idempotent, and must run before any service reads its credentials.
    migrateLegacyAccountStorage()

    return UsageService(
        credentialsStore: StoredCredentialsStore(directoryURL: account.directoryURL()),
        // The ~/.claude.json fallback reports Claude Code's login, which would show
        // the same email for both accounts. Always resolve the email from /userinfo.
        localProfileLoader: { nil },
        account: account
    )
}

/// The menu bar item's content. Kept as its own view so it redraws when its own
/// account updates, rather than whenever either account does.
private struct MenuBarLabel: View {
    @ObservedObject var service: UsageService

    var body: some View {
        Image(nsImage: service.isAuthenticated
            ? renderIcon(pct5h: service.pct5h, pct7d: service.pct7d)
            : renderUnauthenticatedIcon()
        )
    }
}

@main
struct ClaudeUsageBarApp: App {
    @StateObject private var firstService = makeService(for: .first)
    @StateObject private var secondService = makeService(for: .second)
    @StateObject private var firstHistory = UsageHistoryService(
        historyFileURL: Account.first.historyFileURL()
    )
    @StateObject private var secondHistory = UsageHistoryService(
        historyFileURL: Account.second.historyFileURL()
    )
    @StateObject private var notificationService = NotificationService()
    @StateObject private var appUpdater = AppUpdater()

    var body: some Scene {
        MenuBarExtra {
            PopoverView(
                service: firstService,
                historyService: firstHistory,
                notificationService: notificationService,
                appUpdater: appUpdater
            )
        } label: {
            MenuBarLabel(service: firstService)
                .task {
                    // Auto-mark existing users as setup-complete
                    if firstService.isAuthenticated && !UserDefaults.standard.bool(forKey: "setupComplete") {
                        UserDefaults.standard.set(true, forKey: "setupComplete")
                    }
                    start(firstService, history: firstHistory)
                }
        }
        .menuBarExtraStyle(.window)

        MenuBarExtra {
            PopoverView(
                service: secondService,
                historyService: secondHistory,
                notificationService: notificationService,
                appUpdater: appUpdater
            )
        } label: {
            MenuBarLabel(service: secondService)
                .task {
                    start(secondService, history: secondHistory)
                }
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsWindowContent(
                services: [firstService, secondService],
                notificationService: notificationService
            )
        }
        .windowResizability(.contentSize)
        .windowStyle(.titleBar)
    }

    private func start(_ service: UsageService, history: UsageHistoryService) {
        history.loadHistory()
        service.historyService = history
        service.notificationService = notificationService
        service.startPolling()
    }
}
