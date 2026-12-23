public import Cardinal
public import Git
public import Time

extension Census {
    // UNFROZEN: A record of fields still being designed.
    public struct Growth: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let run: String
        public let at: Time.Instant
        public let isJudged: Bool
        public let allowance: Cardinal
        public let targets: [Target]
        public let commits: [Commit]

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            run: String,
            at: Time.Instant,
            isJudged: Bool,
            allowance: Cardinal,
            targets: [Target],
            commits: [Commit]
        ) {
            self.repository = repository
            self.head = head
            self.run = run
            self.at = at
            self.isJudged = isJudged
            self.allowance = allowance
            self.targets = targets
            self.commits = commits
        }
    }
}

extension Census.Check {
    public init(growth: Census.Growth, after earlier: Census.Growth.Held?) {
        let (state, detail) = Census.Growth.judged(growth, after: earlier)
        self.init(repository: growth.repository, head: growth.head, kind: .growth, state: state, detail: detail, run: growth.run, at: growth.at)
    }
}

extension Census.Growth {
    static func judged(_ growth: Self, after earlier: Held?) -> (state: Census.Check.State, detail: String) {
        guard let earlier else { return (.notrun, "not measured: no earlier count is held") }
        guard let commits = commits(of: growth, after: earlier.head) else {
            return (.notrun, "not measured: the earlier count's commit \(short(earlier.head)) is not among the \(growth.commits.count) commits read")
        }
        let before = Dictionary(earlier.targets.map { ($0.name, $0.lines) }, uniquingKeysWith: { first, _ in first })
        var growing: [String: [Commit]] = [:]
        for commit in commits { for target in commit.targets { growing[target, default: []].append(commit) } }
        var found: [String] = []
        var unread: Set<String> = []
        for target in growth.targets {
            guard let lines = before[target.name], target.lines > lines + growth.allowance else { continue }
            let commits = growing[target.name] ?? []
            unread.formUnion(commits.compactMap(Commit.unread(in:)))
            let faults = commits.compactMap(Commit.fault(of:))
            guard !faults.isEmpty else { continue }
            found.append("\(target.name) grew from \(lines) to \(target.lines) lines, more than \(growth.allowance) (\(faults.joined(separator: "; ")))")
        }
        let note = unread.isEmpty ? "" : "; not read, so passed: \(unread.sorted().joined(separator: ", "))"
        guard !found.isEmpty else {
            return (.green, "no target grew by more than \(growth.allowance) lines in commits that name no open issue\(note)")
        }
        let advice = "Look here: put the code in the lowest package that owns the idea, or name in the commit message the open issue that asks for the growth"
        return (growth.isJudged ? .red : .green, "\(growth.isJudged ? "" : "note: ")\(found.joined(separator: ". ")). \(advice)\(note)")
    }

    private static func commits(of growth: Self, after earlier: Git.Object.ID) -> [Commit]? {
        let parents = Dictionary(growth.commits.map { ($0.id, $0.parents) }, uniquingKeysWith: { first, _ in first })
        guard parents[earlier] != nil else { return nil }
        var known: Set<Git.Object.ID> = [earlier]
        var pending = [earlier]
        while let next = pending.popLast() {
            for parent in parents[next] ?? [] where known.insert(parent).inserted { pending.append(parent) }
        }
        return growth.commits.filter { !known.contains($0.id) }
    }

    static func short(_ commit: Git.Object.ID) -> Substring { commit.description.prefix(12) }
}
