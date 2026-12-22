import GitHub
public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census {
    @Coded(nulls: .omitted)
    public struct Verdict: Hashable, Sendable {
        public let report: Report
        public let key: String
        public let judgement: Judgement
        public let job: Census.Verdict.Job?
        public var destination: Census.Package.ID?
        public var issue: Census.Exception.Issue?
        public let who: String?
        public let reason: String

        public init(
            report: Report,
            key: String,
            judgement: Judgement,
            job: Census.Verdict.Job? = nil,
            destination: Census.Package.ID? = nil,
            issue: Census.Exception.Issue? = nil,
            who: String? = nil,
            reason: String
        ) {
            self.report = report
            self.key = key
            self.judgement = judgement
            self.job = job
            self.destination = destination
            self.issue = issue
            self.who = who
            self.reason = reason
        }
    }
}

extension Census.Verdict {
    public typealias Job = Tagged<Census.Verdict, Int>
}

extension Census.Verdict {
    public init(namesake repository: Census.Repository.ID, path: Census.Declaration.Path, judgement: Judgement, job: Census.Verdict.Job? = nil, reason: String) {
        self.init(report: .namesake, key: Self.key(namesake: repository, path: path), judgement: judgement, job: job, reason: reason)
    }

    public init(shape kind: Census.Declaration.Kind, text: String, judgement: Judgement, job: Census.Verdict.Job? = nil, reason: String) {
        self.init(report: .shape, key: Self.key(shape: kind, text: text), judgement: judgement, job: job, reason: reason)
    }

    public static func key(namesake repository: Census.Repository.ID, path: Census.Declaration.Path) -> String {
        repository.underlying.lowercased() + " " + path.description
    }

    public static func key(shape kind: Census.Declaration.Kind, text: String) -> String {
        kind.rawValue + " " + text
    }

    public static func refusal(of verdict: Self) -> String? {
        if verdict.reason.isEmpty { return "a verdict says why" }
        guard Judgement.judging(verdict.report).contains(verdict.judgement) else {
            return "a verdict on \(verdict.report) is one of " + Judgement.judging(verdict.report).map(\.rawValue).joined(separator: ", ")
        }
        if verdict.judgement == .duplicate, verdict.job == nil { return "a duplicate names the job that removes it" }
        if verdict.judgement == .different, verdict.job != nil { return "a type that differs in meaning has no job" }
        if verdict.judgement == .moves, verdict.destination == nil { return "what moves names the package it moves to" }
        if verdict.judgement == .rule, verdict.job == nil, verdict.issue == nil { return "a wrong rule names the job or the issue that improves it" }
        if verdict.judgement == .exception, verdict.issue == nil || (verdict.who ?? "").isEmpty {
            return "an exception names an open issue and who gave it"
        }
        return nil
    }
}

extension Census.Verdict {
    public init(
        finding: Census.Finding,
        judgement: Judgement,
        job: Census.Verdict.Job? = nil,
        destination: Census.Package.ID? = nil,
        issue: Census.Exception.Issue? = nil,
        who: String? = nil,
        reason: String
    ) {
        self.init(
            report: Report(finding.rule) ?? .thinning,
            key: Self.key(finding: finding),
            judgement: judgement,
            job: job,
            destination: destination,
            issue: issue,
            who: who,
            reason: reason
        )
    }

    public static func key(finding: Census.Finding) -> String {
        let detail = finding.detail
        let ends: [String] =
            switch finding.rule {
            case .generalBody: [" names at most ", " names no type of a package"]
            case .bodyCopy: [" has the same body as "]
            case .repeatedPassage: [" repeats statements of "]
            case .sharedPassage: [" shares statements with "]
            case .lowerPassage: [" has statements a package it takes has: "]
            case .sharedNumber: [", as does "]
            case .unlinkedParts: [": "]
            default: []
            }
        let subject = ends.compactMap { detail.firstRange(of: $0)?.lowerBound }.min().map { String(detail[..<$0]) } ?? detail
        return finding.package.underlying.lowercased() + " " + subject
    }

    public static func key(thinning repository: Census.Repository.ID) -> String { repository.underlying.lowercased() }

    public func shown(hiding hides: (Census.Repository.ID) -> Bool) -> Self {
        var shown = self
        if let issue, hides(.init(issue.repository.description)) { shown.issue = nil }
        if let destination, hides(.init(destination.underlying.split(separator: "/").prefix(2).joined(separator: "/"))) { shown.destination = nil }
        return shown
    }
}

extension Census.Verdict: JSON.Coded {}
