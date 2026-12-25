public import Census
public import Git
public import Sweep

extension Census.Server {
    public struct Settings: Swift.Sendable, Swift.Equatable {
        public var described: Swift.Bool
        public var workflow: Workflow?

        public enum Workflow: Swift.String, Swift.Sendable, Swift.Equatable {
            case standard
            case differs
            case missing
            case unanswered
        }

        public init(described: Swift.Bool, workflow: Workflow?) {
            self.described = described
            self.workflow = workflow
        }
    }
}

extension Census.Server.Settings {
    public init(description: Swift.String?, workflow: Workflow?) {
        self.init(described: description.map { !$0.allSatisfy(\.isWhitespace) } ?? false, workflow: workflow)
    }

    public static func fails(
        description: Swift.String? = "",
        ci text: Swift.String? = "name: Must fail"
    ) -> Swift.Bool {
        let settings = Self(description: description, workflow: workflow(of: text))
        return !settings.described && settings.workflow == .differs
            && settings.missing == ["the repository has no description", "ci.yml differs from the standard one"]
    }

    public static func counted(_ line: Sweep::Sweep.Settings, holds: Swift.Bool) -> Sweep::Sweep.Settings {
        guard !holds else { return line }
        return .init(
            check: .init(
                name: line.check.name,
                owner: line.check.owner,
                sha: line.check.sha,
                state: .notrun,
                detail: Census.Controls.unmeasured
            )
        )
    }

    public var missing: [Swift.String] {
        var missing: [Swift.String] = []
        if !described { missing.append("the repository has no description") }
        if workflow == .missing { missing.append("no ci.yml") }
        if workflow == .differs { missing.append("ci.yml differs from the standard one") }
        return missing
    }

    public func line(owner: Swift.String, name: Swift.String, sha: Git.Object.ID) -> Sweep::Sweep.Settings {
        let missing = self.missing
        var detail = missing
        if workflow == .unanswered { detail.append("GitHub did not answer about ci.yml") }
        if detail.isEmpty {
            detail = [workflow == nil ? "the repository has a description" : "the repository has a description, ci.yml is the standard one"]
        }
        return .init(
            check: .init(
                name: name,
                owner: owner,
                sha: sha,
                state: !missing.isEmpty ? .red : workflow == .unanswered ? .notrun : .green,
                detail: detail.joined(separator: ", ")
            ),
            standing: .init(described: described, ci: workflow?.rawValue)
        )
    }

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
        let isJob = first.hasPrefix("  ") && !first.hasPrefix("   ")
        return isJob && rest.allSatisfy { $0.hasPrefix("  ") } ? .standard : .differs
    }

    public static func notrun(owner: Swift.String, name: Swift.String, sha: Git.Object.ID, detail: Swift.String) -> Sweep::Sweep.Settings {
        .init(check: .init(name: name, owner: owner, sha: sha, state: .notrun, detail: Swift.String(detail.prefix(300))))
    }

    public static func slice(_ names: [Swift.String], number slice: Swift.Int, of slices: Swift.Int) -> [Swift.String] {
        guard slices > 1 else { return names.sorted() }
        let start = ((slice % slices) + slices) % slices
        return names.sorted().enumerated().filter { $0.offset % slices == start }.map(\.element)
    }
}
