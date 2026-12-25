public import Cardinal
import Coder_Macros
public import Git
public import GitHub_API
import Git_JSON
public import JSON
import JSON_Macros

extension Census.Statements {
    // UNFROZEN: a row of the inventory as it is stated; gains a field for each new column.
    @Coded
    public struct Repository: Hashable, Sendable {
        public var repository: GitHub.API.Repository.Slug
        public var `class`: JSON.Change<Census.Statements.Text<Census.Repository.Class>> = .kept
        public var governs: JSON.Change<Bool> = .kept
        public var readme: JSON.Change<Census.Statements.Text<String>> = .kept
        public var vendor: JSON.Change<Census.Statements.Text<String>> = .kept
        public var clash: JSON.Change<Census.Statements.Text<String>> = .kept
        public var platforms: JSON.Change<[String]> = .kept
        @Named("embedded-target") public var target: JSON.Change<Census.Statements.Text<String>> = .kept
        public var upstream: JSON.Change<Census.Statements.Text<String>> = .kept
        public var matches: JSON.Change<Census.Statements.Text<String>> = .kept
        public var baseline: JSON.Change<Census.Statements.Text<Git.Object.ID>> = .kept
        public var ci: JSON.Change<Census.Statements.Text<String>> = .kept
        public var role: JSON.Change<Census.Statements.Text<String>> = .kept
        public var latest: JSON.Change<Census.Statements.Text<String>> = .kept
        public var organization: JSON.Change<Census.Statements.Text<String>> = .kept
        public var layer: JSON.Change<Census.Statements.Text<Census.Repository.Layer>> = .kept
        @Named("upstream-tests") public var tests: JSON.Change<Cardinal> = .kept
        @Named("upstream-passing") public var passing: JSON.Change<Cardinal> = .kept
        public var differences: JSON.Change<[String]> = .kept
        public var exceptions: JSON.Change<[Census.Statements.Exception]> = .kept
        public var later: JSON.Change<[Census.RFC.Answer]> = .kept
        public var tagged: JSON.Change<[String]> = .kept
        public var names: JSON.Change<[String]> = .kept
        public var visibility: GitHub.API.Repository.Visibility?
        public var archived: Bool?
        public var formerly: GitHub.API.Repository.Slug?
    }
}

extension Census.Statements.Repository {
    public init(of repository: GitHub.API.Repository.Slug) {
        self.init(repository: repository, class: .kept)
    }
}

extension Census.Statements.Repository: JSON.Coded {}

extension Census.Placement.Change {
    public init?(_ row: Census.Statements.Repository) {
        guard row.visibility != nil || row.archived != nil else { return nil }
        self.init(repository: row.repository, visibility: row.visibility, archived: row.archived)
    }
}

extension Census.Placement.Rename {
    public init?(_ row: Census.Statements.Repository) {
        guard let former = row.formerly else { return nil }
        self.init(of: former, to: row.repository)
    }
}
