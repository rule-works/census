import Coder_Macros
public import GitHub_API
public import JSON
import JSON_Macros
import JSON_Tagged
import Tagged

extension Census.Statements {
    // UNFROZEN: a verdict as it is stated; gains a field for each new part of a report.
    @Coded(nulls: .omitted)
    public struct Verdict: Hashable, Sendable {
        public var report: Census.Verdict.Report
        public var repository: GitHub.API.Repository.Slug?
        @Named("path") public var type: String?
        public var kind: String?
        public var shape: String?
        public var package: String?
        public var detail: String?
        public var destination: String?
        public var issue: String?
        public var who: String?
        public var verdict: Census.Verdict.Judgement
        public var job: Census.Verdict.Job?
        public var reason: String
    }
}

extension Census.Statements.Verdict: JSON.Coded {}

extension Census.Statements.Verdict {
    func text(_ field: KeyPath<Self, String?>) -> String? {
        self[keyPath: field].flatMap { $0.isEmpty ? nil : $0 }
    }

    var key: String {
        get throws(Census.Statements.Refusal) {
            switch report {
            case .namesake:
                guard let repository, let type = text(\.type) else { throw .init("names no repository and path") }
                return Census.Verdict.key(namesake: .init(repository.description), path: .init(dotted: type))

            case .shape:
                guard let kind = text(\.kind).flatMap(Census.Declaration.Kind.init(rawValue:)), let shape = text(\.shape) else {
                    throw .init("names no kind and shape")
                }
                return Census.Verdict.key(shape: kind, text: shape)

            case .conformance:
                guard let repository, let target = text(\.package), let type = text(\.type) else { throw .init("names no repository, package and path") }
                return Census.Verdict.key(conformance: text(\.detail) ?? "", type: type, target: target, of: .init(repository.description))

            case .thinning:
                guard let repository else { throw .init("names no repository") }
                return Census.Verdict.key(thinning: .init(repository.description))

            case .generalBody, .unlinkedParts, .bodyCopy, .repeatedPassage, .sharedPassage, .lowerPassage, .sharedNumber:
                guard let rule = report.rule, let package = text(\.package), let detail = text(\.detail) else {
                    throw .init("names no package and detail")
                }
                return Census.Verdict.key(finding: .init(rule: rule, package: .init(package), detail: detail))
            }
        }
    }
}

extension Census.Verdict {
    public init(_ row: Census.Statements.Verdict) throws(Census.Statements.Refusal) {
        let named = row.text(\.issue)
        let issue = named.flatMap(Census.Exception.Issue.init)
        if named != nil, issue == nil { throw .init("names an issue that is no owner/name#number") }
        let typed = row.report == .namesake || row.report == .shape || row.report == .conformance
        self.init(
            report: row.report,
            key: try row.key,
            judgement: row.verdict,
            job: row.job,
            destination: typed ? nil : row.text(\.destination).map { Census.Package.ID($0) },
            issue: typed ? nil : issue,
            who: typed ? nil : row.text(\.who),
            reason: row.reason
        )
        if let refusal = Self.refusal(of: self) { throw .init(refusal) }
    }
}
