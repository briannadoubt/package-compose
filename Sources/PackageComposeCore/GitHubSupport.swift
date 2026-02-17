import Foundation

public struct GitHubRepositoryRef: Sendable, Equatable {
    public let owner: String
    public let name: String

    public init(owner: String, name: String) {
        self.owner = owner
        self.name = name
    }

    public var fullName: String { "\(owner)/\(name)" }

    public static func parse(from urlString: String) -> GitHubRepositoryRef? {
        if let https = parseHTTPS(urlString) {
            return https
        }
        return parseSSH(urlString)
    }

    private static func parseHTTPS(_ value: String) -> GitHubRepositoryRef? {
        guard let url = URL(string: value), url.host?.lowercased() == "github.com" else { return nil }
        let components = url.path.split(separator: "/").map(String.init)
        guard components.count >= 2 else { return nil }
        let owner = components[0]
        let repo = normalizeRepoName(components[1])
        guard !owner.isEmpty, !repo.isEmpty else { return nil }
        return GitHubRepositoryRef(owner: owner, name: repo)
    }

    private static func parseSSH(_ value: String) -> GitHubRepositoryRef? {
        guard value.hasPrefix("git@github.com:") else { return nil }
        let suffix = value.replacingOccurrences(of: "git@github.com:", with: "")
        let components = suffix.split(separator: "/").map(String.init)
        guard components.count == 2 else { return nil }
        let owner = components[0]
        let repo = normalizeRepoName(components[1])
        guard !owner.isEmpty, !repo.isEmpty else { return nil }
        return GitHubRepositoryRef(owner: owner, name: repo)
    }

    private static func normalizeRepoName(_ value: String) -> String {
        value.hasSuffix(".git") ? String(value.dropLast(4)) : value
    }
}

public protocol GitHubCLIControlling {
    func ensureCLIAvailable() throws
    func ensureAuthenticated() throws
    func createDraftPR(request: DraftPRRequest) throws -> String
}

public struct DraftPRRequest: Sendable, Equatable {
    public let repository: GitHubRepositoryRef
    public let base: String
    public let head: String
    public let title: String
    public let body: String

    public init(repository: GitHubRepositoryRef, base: String, head: String, title: String, body: String) {
        self.repository = repository
        self.base = base
        self.head = head
        self.title = title
        self.body = body
    }

    public var renderedCommand: String {
        let bodyText = body.replacingOccurrences(of: "\n", with: "\\n")
        return [
            "gh", "pr", "create",
            "--repo", shellEscape(repository.fullName),
            "--base", shellEscape(base),
            "--head", shellEscape(head),
            "--title", shellEscape(title),
            "--body", shellEscape(bodyText),
            "--draft"
        ].joined(separator: " ")
    }

    private func shellEscape(_ value: String) -> String {
        if value.rangeOfCharacter(from: .whitespacesAndNewlines) == nil && !value.contains("'") {
            return value
        }
        return "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}

public struct GitHubCLIController: GitHubCLIControlling {
    private let shell: any ShellRunning

    public init(shell: any ShellRunning = SystemShell()) {
        self.shell = shell
    }

    public func ensureCLIAvailable() throws {
        let result = try shell.run("/usr/bin/env", ["gh", "--version"])
        guard result.exitCode == 0 else {
            throw PackageComposeError.commandFailed("GitHub CLI is not available. Install `gh` and retry.")
        }
    }

    public func ensureAuthenticated() throws {
        let result = try shell.run("/usr/bin/env", ["gh", "auth", "status"])
        guard result.exitCode == 0 else {
            throw PackageComposeError.commandFailed("GitHub CLI is not authenticated. Run `gh auth login` and retry.")
        }
    }

    public func createDraftPR(request: DraftPRRequest) throws -> String {
        let result = try shell.run("/usr/bin/env", [
            "gh", "pr", "create",
            "--repo", request.repository.fullName,
            "--base", request.base,
            "--head", request.head,
            "--title", request.title,
            "--body", request.body,
            "--draft"
        ])

        guard result.exitCode == 0 else {
            let details = [result.stdout, result.stderr].joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            throw PackageComposeError.commandFailed(
                "Failed creating PR for \(request.repository.fullName). Ensure the head branch exists remotely. \(details)"
            )
        }

        return result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
