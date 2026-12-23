public import Census
public import GitHub
public import JSON

extension Census.Server {
    /// What GitHub says of five settings of a repository: whether a description is set, whether `main` and the tags are protected, and whether
    /// private vulnerability reporting and secret scanning are on. `scanning` is nil when GitHub did not say: it tells
    /// a token without admin rights nothing of a repository's security and analysis.
    public struct Settings: Swift.Sendable, Swift.Equatable {
        public var main: Swift.Bool
        public var tags: Swift.Bool
        public var reporting: Swift.Bool
        public var scanning: Swift.Bool?
        /// Whether the repository has a description on GitHub.
        public var described: Swift.Bool
        /// How the repository's `.github/workflows/ci.yml` stands against the standard one; nil when it was not asked
        /// or not read.
        public var workflow: Workflow?

        /// How a repository's `ci.yml` stands against the standard one.
        public enum Workflow: Swift.String, Swift.Sendable, Swift.Equatable {
            case standard
            case differs
            case missing
        }

        public init(
            main: Swift.Bool,
            tags: Swift.Bool,
            reporting: Swift.Bool,
            scanning: Swift.Bool?,
            described: Swift.Bool = true,
            workflow: Workflow? = .standard
        ) {
            self.workflow = workflow
            self.described = described
            self.main = main
            self.tags = tags
            self.reporting = reporting
            self.scanning = scanning
        }
    }
}

extension Census.Server.Settings {
    public init(
        rules: [GitHub.Ruleset.Rule],
        rulesets: [GitHub.Ruleset.Detail],
        reporting: GitHub.Repository.Reporting,
        security: GitHub.Repository.Security?,
        description: Swift.String? = "",
        workflow: Workflow? = .standard
    ) {
        let types = Swift.Set(rules.map(\.type))
        self.init(
            main: types.contains("deletion") && types.contains("non_fast_forward"),
            tags: rulesets.contains(where: Self.protectsTags),
            reporting: reporting.isEnabled,
            scanning: security?.isScanning,
            described: description.map { !$0.allSatisfy(\.isWhitespace) } ?? false,
            workflow: workflow
        )
    }

    public static func protectsTags(_ ruleset: GitHub.Ruleset.Detail) -> Swift.Bool {
        ruleset.target == "tag" && ruleset.enforcement == "active" && ruleset.include.contains("~ALL") && ruleset.exclude.isEmpty
            && ["creation", "update", "deletion"].allSatisfy(ruleset.rules.contains) && ruleset.bypass == "never"
    }

    func set(of repository: GitHub.Repository.Slug, github: GitHub.Repositories) async -> [Swift.String] {
        var failures: [Swift.String] = []
        func attempt(_ what: Swift.String, _ write: () async throws(GitHub.Failure) -> Void) async {
            do throws(GitHub.Failure) { try await write() } catch { failures.append("\(what) could not be set: \(error)") }
        }
        if !reporting {
            await attempt("private vulnerability reporting") { () async throws(GitHub.Failure) in try await github.report(repository) }
        }
        if scanning != true {
            await attempt("secret scanning") { () async throws(GitHub.Failure) in
                try await github.update(repository, .init(security: .init(isScanning: true)))
            }
        }
        return failures
    }

    /// What is not set, in words; nothing when all four are, or when secret scanning is not known and the other three
    /// are.
    public var missing: [Swift.String] {
        var missing: [Swift.String] = []
        if !main { missing.append("main is not protected") }
        if !tags { missing.append("tags are not protected") }
        if !reporting { missing.append("private vulnerability reporting is off") }
        if scanning == false { missing.append("secret scanning is off") }
        if !described { missing.append("the repository has no description") }
        if workflow == .missing { missing.append("no ci.yml") }
        if workflow == .differs { missing.append("ci.yml differs from the standard one") }
        return missing
    }

    /// The line of the check settings for the repository `owner`/`name` at `sha`: green when all that is known is set, red
    /// with what is not. When secret scanning is not known, the detail says so and its field is null.
    /// `failures` says what could not be set, and makes the line red.
    public func line(owner: Swift.String, name: Swift.String, sha: Swift.String, failures: [Swift.String] = []) -> JSON {
        let missing = self.missing
        var detail: [Swift.String]
        if !missing.isEmpty {
            detail = missing
        } else if scanning == nil {
            detail = ["main and tags protected, private vulnerability reporting on"]
        } else {
            detail = ["main and tags protected, private vulnerability reporting and secret scanning on"]
        }
        if scanning == nil { detail.append("secret scanning is not known") }
        detail += failures
        return .object([
            ("name", .string(name)), ("owner", .string(owner)), ("sha", .string(sha)),
            ("state", .string(missing.isEmpty && failures.isEmpty ? "green" : "red")),
            ("detail", .string(detail.joined(separator: ", "))),
            ("main", .bool(main)), ("tags", .bool(tags)), ("reporting", .bool(reporting)), ("scanning", scanning.map(JSON.bool) ?? .null), ("described", .bool(described)),
            ("ci", workflow.map { .string($0.rawValue) } ?? .null),
        ])
    }

    /// The start of the `.github/workflows/ci.yml` of a package repository whose class is integrated: it calls the
    /// shared workflow of the organization's `.github` repository.
    public static let standardWorkflow = """
        name: CI

        on:
          push:
            branches:
              - main
          pull_request:
            branches:
              - main
          merge_group:
            types:
              - checks_requested
          workflow_dispatch:

        permissions:
          actions: read
          contents: read

        concurrency:
          group: ci-${{ github.ref }}
          cancel-in-progress: ${{ github.event_name == 'pull_request' }}

        jobs:
          ci:
            if: ${{ !github.event.repository.private }}
            name: ci / matrix
            uses: rule-codes/.github/.github/workflows/swift-ci.yml@main
        """

    /// How `text`, the content of a repository's `ci.yml` (nil when it holds none), stands against the standard one.
    /// It is standard when it is the standard one, whose job `ci` may pass inputs to the shared workflow (`with:`,
    /// for a database service or a Windows build) and which jobs of the repository's own may follow. Blank lines,
    /// lines that are only a comment, line endings and blank space at the end of a line do not count.
    public static func workflow(of text: Swift.String?) -> Workflow {
        guard let text else { return .missing }
        func lines(_ text: Swift.String) -> [Swift.String] {
            text.split(whereSeparator: \.isNewline).compactMap { line in
                var line = Swift.String(line)
                while let last = line.last, last.isWhitespace { line.removeLast() }
                let content = line.drop(while: \.isWhitespace)
                return content.isEmpty || content.hasPrefix("#") ? nil : line
            }
        }
        let standard = lines(standardWorkflow)
        let held = lines(text)
        guard held.starts(with: standard) else { return .differs }
        var rest = held.dropFirst(standard.count)
        if rest.first == "    with:" { rest = rest.dropFirst().drop { $0.hasPrefix("      ") } }
        guard let first = rest.first else { return .standard }
        // What follows is a further job: its name two spaces in, and no line further out.
        let isJob = first.hasPrefix("  ") && !first.hasPrefix("   ")
        return isJob && rest.allSatisfy { $0.hasPrefix("  ") } ? .standard : .differs
    }

    /// The line of a repository GitHub did not answer about: the check did not run.
    public static func notrun(owner: Swift.String, name: Swift.String, sha: Swift.String, detail: Swift.String) -> JSON {
        .object([
            ("name", .string(name)), ("owner", .string(owner)), ("sha", .string(sha)), ("state", .string("notrun")),
            ("detail", .string(Swift.String(detail.prefix(300)))),
        ])
    }

    /// Slice `slice` of `names`, sorted and read in `slices` slices: every `slices`-th name, so that the slices
    /// together hold each name once.
    public static func slice(_ names: [Swift.String], number slice: Swift.Int, of slices: Swift.Int) -> [Swift.String] {
        guard slices > 1 else { return names.sorted() }
        let start = ((slice % slices) + slices) % slices
        return names.sorted().enumerated().filter { $0.offset % slices == start }.map(\.element)
    }
}
