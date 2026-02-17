import Foundation

public struct UpgradePRAssistantOptions: Sendable, Equatable {
    public let autoApprove: Bool
    public let dryRun: Bool
    public let baseBranch: String
    public let headPrefix: String?
    public let titlePrefix: String?

    public init(
        autoApprove: Bool = false,
        dryRun: Bool = false,
        baseBranch: String = "main",
        headPrefix: String? = nil,
        titlePrefix: String? = nil
    ) {
        self.autoApprove = autoApprove
        self.dryRun = dryRun
        self.baseBranch = baseBranch
        self.headPrefix = headPrefix
        self.titlePrefix = titlePrefix
    }
}

public struct UpgradePRAssistant {
    private let gh: any GitHubCLIControlling

    public init(gh: any GitHubCLIControlling = GitHubCLIController()) {
        self.gh = gh
    }

    public func run(plan: UpgradePlan, options: UpgradePRAssistantOptions = .init()) throws {
        if !options.dryRun {
            try gh.ensureCLIAvailable()
            try gh.ensureAuthenticated()
        }

        print(plan.rendered)
        print("")

        if options.autoApprove {
            try runAutomatic(plan: plan, options: options)
            return
        }

        guard confirm(prompt: "Start interactive draft PR creation? [y/N]: ", defaultValue: false) else {
            print("Cancelled before creating PRs.")
            return
        }

        let defaultBase = promptLine("Base branch to target", defaultValue: options.baseBranch)
        let defaultHeadPrefix = promptLine(
            "Head branch prefix",
            defaultValue: options.headPrefix ?? "upgrade/\(plan.fromLayer)-\(plan.bump.rawValue)"
        )
        let defaultTitlePrefix = promptLine(
            "PR title prefix",
            defaultValue: options.titlePrefix ?? "[\(plan.bump.rawValue.uppercased())] \(plan.fromLayer) wave"
        )

        var createdCount = 0
        var skippedCount = 0

        waveLoop: for (index, wave) in plan.orderedLayers.enumerated() {
            print("")
            print("Wave \(index + 1): \(wave.layer)")

            for repository in wave.repositories.sorted(by: { $0.url < $1.url }) {
                guard let githubRepo = GitHubRepositoryRef.parse(from: repository.url) else {
                    print("  - skip (not GitHub URL): \(repository.url)")
                    skippedCount += 1
                    continue
                }

                let defaultHead = "\(defaultHeadPrefix)-\(wave.layer)"
                let defaultTitle = "\(defaultTitlePrefix) \(wave.layer): \(githubRepo.name)"
                let defaultBody = """
                This draft PR is part of the `\(plan.bump.rawValue)` upgrade wave from `\(plan.fromLayer)` to `\(plan.toLayer)`.

                Wave: \(wave.layer)
                Repository: \(githubRepo.fullName)
                Target requirement: \(repository.requirement.renderedClause)
                """

                print("  Repository: \(githubRepo.fullName)")
                print("  Suggested requirement: \(repository.requirement.renderedClause)")
                print("  Suggested head: \(defaultHead)")
                print("  Suggested title: \(defaultTitle)")

                let decision = promptLine("  Action [c=create, s=skip, q=quit]", defaultValue: "s").lowercased()
                if decision == "q" {
                    break waveLoop
                }
                if decision != "c" {
                    skippedCount += 1
                    continue
                }

                let base = promptLine("    Base branch", defaultValue: defaultBase)
                let head = promptLine("    Head branch (must exist remotely)", defaultValue: defaultHead)
                let title = promptLine("    PR title", defaultValue: defaultTitle)
                let body = promptMultiline(defaultValue: defaultBody)

                guard confirm(prompt: "    Create draft PR for \(githubRepo.fullName)? [y/N]: ", defaultValue: false) else {
                    skippedCount += 1
                    continue
                }

                let request = DraftPRRequest(
                    repository: githubRepo,
                    base: base,
                    head: head,
                    title: title,
                    body: body
                )

                do {
                    if options.dryRun {
                        print("    DRY RUN: \(request.renderedCommand)")
                        createdCount += 1
                        continue
                    }

                    let url = try gh.createDraftPR(request: request)
                    createdCount += 1
                    print("    Created: \(url)")
                } catch {
                    print("    Failed: \(error.localizedDescription)")
                    let continueAfterFailure = confirm(prompt: "    Continue with next repositories? [Y/n]: ", defaultValue: true)
                    if !continueAfterFailure {
                        break waveLoop
                    }
                }
            }
        }

        print("")
        print("Interactive PR creation complete.")
        print("Draft PRs created: \(createdCount)")
        print("Skipped: \(skippedCount)")
    }

    private func runAutomatic(plan: UpgradePlan, options: UpgradePRAssistantOptions) throws {
        print("Auto-approve mode enabled (`--yes`).")
        if options.dryRun {
            print("Dry-run mode enabled. No PRs will be created.")
        }

        let base = options.baseBranch
        let headPrefix = options.headPrefix ?? "upgrade/\(plan.fromLayer)-\(plan.bump.rawValue)"
        let titlePrefix = options.titlePrefix ?? "[\(plan.bump.rawValue.uppercased())] \(plan.fromLayer) wave"

        var createdCount = 0
        var skippedCount = 0

        for wave in plan.orderedLayers {
            for repository in wave.repositories.sorted(by: { $0.url < $1.url }) {
                guard let githubRepo = GitHubRepositoryRef.parse(from: repository.url) else {
                    print("skip (not GitHub URL): \(repository.url)")
                    skippedCount += 1
                    continue
                }

                let request = DraftPRRequest(
                    repository: githubRepo,
                    base: base,
                    head: "\(headPrefix)-\(wave.layer)",
                    title: "\(titlePrefix) \(wave.layer): \(githubRepo.name)",
                    body: """
                    This draft PR is part of the `\(plan.bump.rawValue)` upgrade wave from `\(plan.fromLayer)` to `\(plan.toLayer)`.

                    Wave: \(wave.layer)
                    Repository: \(githubRepo.fullName)
                    Target requirement: \(repository.requirement.renderedClause)
                    """
                )

                if options.dryRun {
                    print("DRY RUN: \(request.renderedCommand)")
                    createdCount += 1
                    continue
                }

                let url = try gh.createDraftPR(request: request)
                print("Created: \(url)")
                createdCount += 1
            }
        }

        print("")
        print("Upgrade PR flow complete.")
        print("Processed: \(createdCount)")
        print("Skipped: \(skippedCount)")
    }

    private func promptLine(_ prompt: String, defaultValue: String) -> String {
        print("\(prompt) [\(defaultValue)]: ", terminator: "")
        guard let input = readLine(), !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return defaultValue
        }
        return input
    }

    private func promptMultiline(defaultValue: String) -> String {
        print("    PR body (single line for custom, blank uses default): ", terminator: "")
        guard let input = readLine(), !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return defaultValue
        }
        return input
    }

    private func confirm(prompt: String, defaultValue: Bool) -> Bool {
        print(prompt, terminator: "")
        let raw = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        if raw.isEmpty { return defaultValue }
        return raw == "y" || raw == "yes"
    }
}
