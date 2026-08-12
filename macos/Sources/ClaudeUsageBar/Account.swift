import Foundation

/// One Claude login. The `id` is a stable storage slug that never changes, so the
/// on-disk layout survives the user signing in and out with different emails.
struct Account: Identifiable, Hashable {
    let id: String
    let slot: Int

    static let first = Account(id: "1", slot: 1)
    static let second = Account(id: "2", slot: 2)
    static let all = [first, second]

    static func configDirectory(
        fileManager: FileManager = .default
    ) -> URL {
        fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/claude-usage-bar", isDirectory: true)
    }

    func directoryURL(fileManager: FileManager = .default) -> URL {
        Self.configDirectory(fileManager: fileManager)
            .appendingPathComponent("accounts/\(id)", isDirectory: true)
    }

    func historyFileURL(fileManager: FileManager = .default) -> URL {
        directoryURL(fileManager: fileManager).appendingPathComponent("history.json")
    }

    /// Shown in the popover and in notification text until the real email arrives.
    var placeholderLabel: String { "Account \(slot)" }
}

/// Moves a pre-multi-account `credentials.json` / `token` / `history.json` into the
/// first account's folder so an existing sign-in survives the upgrade.
func migrateLegacyAccountStorage(fileManager: FileManager = .default) {
    let root = Account.configDirectory(fileManager: fileManager)
    let destination = Account.first.directoryURL(fileManager: fileManager)

    let legacyNames = ["credentials.json", "token", "history.json"]
    let present = legacyNames.filter {
        fileManager.fileExists(atPath: root.appendingPathComponent($0).path)
    }
    guard present.isEmpty == false else { return }

    do {
        try fileManager.createDirectory(at: destination, withIntermediateDirectories: true)
        try fileManager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: destination.path)
    } catch {
        return
    }

    for name in present {
        let source = root.appendingPathComponent(name)
        let target = destination.appendingPathComponent(name)
        // Never clobber an already-migrated file.
        guard fileManager.fileExists(atPath: target.path) == false else { continue }
        try? fileManager.moveItem(at: source, to: target)
    }
}
