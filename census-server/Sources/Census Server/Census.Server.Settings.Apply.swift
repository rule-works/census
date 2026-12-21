public import Census
public import GitHub

extension Census.Server.Settings {
    /// Sets what a repository's settings lack: the protection of main and of the tags, private vulnerability
    /// reporting and secret scanning. A ruleset is the organization's own in the organizations named, and each
    /// repository's elsewhere, because GitHub refuses a ruleset of an organization on its free plan. What is set
    /// already is not written again.
    public struct Apply: Swift.Sendable {
        /// The organizations whose protection is one ruleset of the organization, in lower case.
        public let organizations: Swift.Set<Swift.String>
        /// The rulesets of an organization this run wrote, so that each is written once in a run.
        var written: Swift.Set<Swift.String> = []

        public init(organizations: [Swift.String]) {
            self.organizations = Swift.Set(organizations.map { $0.lowercased() })
        }
    }
}

extension Census.Server.Settings.Apply {
    /// The protection of main: it is not deleted, and no push rewrites it.
    public static func main(repositories: [Swift.String]?) -> GitHub.Ruleset.Draft {
        .init(name: "Protected main", target: "branch", refs: ["refs/heads/main"], repositories: repositories, rules: ["deletion", "non_fast_forward"])
    }

    /// The protection of the tags: only an administrator makes, moves or deletes one.
    public static func tags(repositories: [Swift.String]?) -> GitHub.Ruleset.Draft {
        .init(
            name: "Protected tags",
            target: "tag",
            refs: ["~ALL"],
            repositories: repositories,
            rules: ["creation", "update", "deletion"],
            bypass: [repositories == nil ? .init(actor: 5, type: "RepositoryRole") : .init(actor: nil, type: "OrganizationAdmin")]
        )
    }

    /// Sets what `settings` says `repository` lacks, and answers what could not be set, in words. One refusal does
    /// not keep the other settings from being set.
    public mutating func set(
        _ settings: Census.Server.Settings,
        of repository: GitHub.Repository.Slug,
        github: GitHub.API
    ) async -> [Swift.String] {
        var failures: [Swift.String] = []
        func attempt(_ what: Swift.String, _ write: () async throws(GitHub.Failure) -> Void) async {
            do throws(GitHub.Failure) { try await write() } catch { failures.append("\(what) could not be set: \(error)") }
        }
        let owner = "\(repository.owner)"
        let isWide = organizations.contains(owner.lowercased())
        var drafts: [GitHub.Ruleset.Draft] = []
        if !settings.main { drafts.append(Self.main(repositories: isWide ? ["~ALL"] : nil)) }
        if !settings.tags { drafts.append(Self.tags(repositories: isWide ? ["~ALL"] : nil)) }
        for draft in drafts {
            if isWide {
                guard written.insert("\(owner.lowercased())/\(draft.name)").inserted else { continue }
                await attempt("the ruleset \(draft.name) of \(owner)") { () async throws(GitHub.Failure) in
                    try await Self.protect(organization: .init(owner), draft, github: github.organizations)
                }
            } else {
                await attempt("the ruleset \(draft.name)") { () async throws(GitHub.Failure) in
                    try await Self.protect(repository: repository, draft, github: github.repositories)
                }
            }
        }
        if !settings.reporting {
            await attempt("private vulnerability reporting") { () async throws(GitHub.Failure) in try await github.repositories.report(repository) }
        }
        if settings.scanning != true {
            await attempt("secret scanning") { () async throws(GitHub.Failure) in
                try await github.repositories.update(repository, .init(security: .init(isScanning: true)))
            }
        }
        return failures
    }

    /// Writes `draft` on the organization: in the place of its ruleset of that name, or as a new one.
    static func protect(
        organization: GitHub.Organization.Name,
        _ draft: GitHub.Ruleset.Draft,
        github: GitHub.Organizations
    ) async throws(GitHub.Failure) {
        if let held = try await github.rulesets(organization).items.first(where: { $0.name == draft.name }) {
            try await github.replace(organization, ruleset: held.id, draft)
        } else {
            try await github.protect(organization, draft)
        }
    }

    /// Writes `draft` on the repository: in the place of its own ruleset of that name, or as a new one.
    static func protect(
        repository: GitHub.Repository.Slug,
        _ draft: GitHub.Ruleset.Draft,
        github: GitHub.Repositories
    ) async throws(GitHub.Failure) {
        if let held = try await github.rulesets(repository, parents: false).items.first(where: { $0.name == draft.name }) {
            try await github.replace(repository, ruleset: held.id, draft)
        } else {
            try await github.protect(repository, draft)
        }
    }
}
