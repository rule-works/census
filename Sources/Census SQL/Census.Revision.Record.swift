#if SQL
    public import Census
    public import Git
    import GitHub_API
    import Package
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Revision {
        @Table("repositoryRevisions")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let id: Int
            public let repository: String
            public let `class`: String?
            public let description: String?
            public let concept: String
            public let head: String
            public let reader: Int
            public let dirty: Bool
            public let content: String?
            public let named: String?
            public let tested: String?

            public init(_ facts: Census.Revision.Facts, id: Census.Revision.ID) {
                let revision = facts.revision
                self.id = id.underlying
                repository = revision.repository.id.underlying
                `class` = facts.class?.rawValue
                description = facts.description
                concept = Package::Package.Concept(revision.repository.id, targets: facts.targets.map(\.name)).text
                head = revision.commit.rawValue
                reader = Census.Revision.Facts.version.underlying
                dirty = revision.dirty
                content = facts.source?.content
                named = facts.source?.named.joined(separator: "\n")
                tested = facts.source?.tested.joined(separator: "\n")
            }
        }
    }

    extension Census.Revision.Record {
        public var source: Census.Source? {
            guard let content, !content.isEmpty else { return nil }
            func lines(_ text: String?) -> [String] { (text ?? "").split(separator: "\n").map(String.init) }
            return .init(content: content, named: lines(named), tested: lines(tested))
        }

        public static func descriptions(in run: Census.Run.ID) -> some SQL::SQL.Statement<(String, String?)> {
            Self.join(Census.Run.Member.all) { $0.id.eq($1.revision) && $1.run.eq(run.underlying) }
                .where { revision, _ in revision.description.isNot(nil) }
                .select { revision, _ in (revision.repository, revision.description) }
        }
    }

    extension SQL::SQL.Where where From == Census.Revision.Record {
        public func sourced(in run: Census.Run.ID) -> some SQL::SQL.Statement<(String, String, String?, String?, String?)> {
            self.where { !$0.dirty && $0.reader.eq(Census.Revision.Facts.version.underlying) && $0.id.in(Census.Run.Member.revisions(in: run)) }
                .select { ($0.repository, $0.head, $0.content, $0.named, $0.tested) }
        }
    }

    extension Census.Revision.Record {
        public static func outdating(_ repository: String) -> SQL::SQL.UpdateOf<Self> {
            let lowered = repository.lowercased()
            return Self.where { $0.repository.lower().eq(lowered) }.update { $0.reader = Census.Revision.Facts.version.underlying - 1 }
        }

        public static func unclassing(_ repository: String) -> SQL::SQL.UpdateOf<Self> {
            let lowered = repository.lowercased()
            return Self.where { $0.repository.lower().eq(lowered) }.update { $0.class = Swift.String?.none }
        }

        public static func classing(_ revisions: [Int], as computed: Census.Repository.Class) -> SQL::SQL.UpdateOf<Self> {
            let word = Swift.String?.some(computed.rawValue)
            return Self.where { $0.id.in(revisions) }.update { $0.class = word }
        }
    }

    extension Census.Revision.Record {
        public static var latest: some SQL::SQL.Statement<Int?> {
            Self.select { $0.id.max() }
        }

        public static func clean(in repositories: [String]) -> some SQL::SQL.Statement<(Int, String, String, Int)> {
            Self.where { !$0.dirty && $0.repository.in(repositories) }.select { ($0.id, $0.repository, $0.head, $0.reader) }
        }

        public static func heads(in run: Census.Run.ID) -> some SQL::SQL.Statement<(String, String)> {
            Self.where { !$0.dirty && $0.reader.eq(Census.Revision.Facts.version.underlying) && $0.id.in(Census.Run.Member.revisions(in: run)) }
                .select { ($0.repository, $0.head) }
        }

        public static func repositories(in run: Census.Run.ID) -> some SQL::SQL.Statement<String> {
            Self.where { $0.id.in(Census.Run.Member.revisions(in: run)) }.select { $0.repository }
        }

        public static func classes(in run: Census.Run.ID) -> some SQL::SQL.Statement<(String, String?, Int?)> {
            Self.where { $0.id.in(Census.Run.Member.revisions(in: run)) }
                .group { $0.repository.lower() }
                .select { ($0.repository.lower(), $0.class.max(), $0.reader.min()) }
        }

        public static func unpackaged(in run: Census.Run.ID) -> some SQL::SQL.Statement<String> {
            Self.where { revision in
                let packaged: some SQL::SQL.Query.Expression<Bool> = Census.Package.Record.where { $0.revision.eq(revision.id) }.exists()
                let failed: some SQL::SQL.Query.Expression<Bool> = Census.Failure.Record.where { $0.revision.eq(revision.id) }.exists()
                return revision.id.in(Census.Run.Member.revisions(in: run)) && !packaged && !failed
            }
            .select { $0.repository.lower() }
        }

        public static var orphans: some SQL::SQL.Statement<Int> {
            Self.where { revision in
                let held: some SQL::SQL.Query.Expression<Bool> = Census.Run.Member.where { $0.revision.eq(revision.id) }.exists()
                let read: some SQL::SQL.Query.Expression<Bool> = Self.all.as(Census.Revision.Other.self)
                    .where { $0.repository.lower().eq(revision.repository.lower()) && $0.head.eq(revision.head) && $0.id > revision.id }
                    .exists()
                let based: some SQL::SQL.Query.Expression<Bool> = Census.Placement.Record.all.based(revision.repository.lower(), at: revision.head).exists()
                let later: some SQL::SQL.Query.Expression<Bool> = Self.all.as(Census.Revision.Other.self)
                    .where { $0.repository.lower().eq(revision.repository.lower()) && $0.id > revision.id }
                    .exists()
                let waiting: some SQL::SQL.Query.Expression<Bool> = revision.dirty && !later
                return !held && !waiting && (read || !based)
            }
            .select { $0.id }
        }

        public static var apart: some SQL::SQL.Statement<Int> {
            Self.where { revision in
                let held: some SQL::SQL.Query.Expression<Bool> = Census.Run.Member.where { $0.revision.eq(revision.id) }.exists()
                return !held && !revision.dirty && revision.reader.neq(0)
            }
            .select { $0.id }
        }

        public static func stripping(_ ids: [Int]) -> SQL::SQL.UpdateOf<Self> {
            Self.where { $0.id.in(ids) }.update { $0.reader = 0 }
        }

        public static func pending(_ repository: String, at head: String, reader: Int) -> some SQL::SQL.Statement<(Int, String?)> {
            Self.where { revision in
                let held: some SQL::SQL.Query.Expression<Bool> = Census.Run.Member.where { $0.revision.eq(revision.id) }.exists()
                return revision.dirty && revision.repository.eq(repository) && revision.head.eq(head) && revision.reader.eq(reader) && !held
            }
            .order { $0.id.desc() }
            .limit(1)
            .select { ($0.id, $0.description) }
        }

        public static func stored(_ repository: String, at head: String, reader: Int) -> some SQL::SQL.Statement<Int> {
            Self.where { !$0.dirty && $0.repository.eq(repository) && $0.head.eq(head) && $0.reader.eq(reader) }
                .limit(1)
                .select { $0.id }
        }

        public static func counting(_ id: Int, pieces: Int) -> SQL::SQL.UpdateOf<Self> {
            let count = Swift.String?.some("\(pieces)")
            return Self.where { $0.id.in([id]) }.update { $0.description = count }
        }

        public static func completing(_ record: Self) -> SQL::SQL.UpdateOf<Self> {
            let (description, computed, dirty) = (record.description, record.class, record.dirty)
            let concept = record.concept
            let (content, named, tested) = (record.content, record.named, record.tested)
            return Self.where { $0.id.in([record.id]) }.update {
                $0.description = description
                $0.concept = concept
                $0.class = computed
                $0.dirty = dirty
                $0.content = content
                $0.named = named
                $0.tested = tested
            }
        }

        public static func newest(of repositories: [String], at head: String) -> some SQL::SQL.Statement<Int?> {
            Self.where { !$0.dirty && $0.repository.lower().in(repositories) && $0.head.eq(head) }.select { $0.id.max() }
        }

        public static func current(of repository: String, in run: Census.Run.ID) -> some SQL::SQL.Statement<(Int, String)> {
            Self.where { $0.repository.lower().eq(repository) && $0.id.in(Census.Run.Member.revisions(in: run)) }
                .order { $0.id.desc() }
                .limit(1)
                .select { ($0.id, $0.head) }
        }

        public static func apart(of repositories: [String], in run: Census.Run.ID) -> some SQL::SQL.Statement<String> {
            Self.where { revision in
                revision.repository.lower().in(repositories) && revision.id.in(Census.Run.Member.revisions(in: run))
                    && Census.Placement.Record.where { placement in
                        let slug: some SQL::SQL.Query.Expression<String> = placement.owner + "/" + placement.name.lower()
                        return slug.eq(revision.repository.lower()) && (placement.baselines.isNot(nil) || placement.baseline.isNot(nil)) && !placement.bases(revision.head)
                    }
                    .exists()
            }
            .select { $0.repository.lower() }
        }

        public static func removal(of ids: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.id.in(ids) }.delete()
        }

        public static func stamping(from first: Census.Revision.ID) -> SQL::SQL.UpdateOf<Self> {
            Self.where { revision in
                revision.id >= first.underlying
                    && Census.Placement.Record.where { placement in
                        (placement.owner + "/" + placement.name.lower()).eq(revision.repository.lower()) && placement.class.isNot(nil)
                    }
                    .exists()
            }
            .update { revision in
                revision.class = Census.Placement.Record.where { placement in
                    (placement.owner + "/" + placement.name.lower()).eq(revision.repository.lower())
                }
                .select { $0.class }
            }
        }
    }

    extension Census.Revision.Record {
        public var commit: Git.Object.ID? { .init(rawValue: head) }

        public static func member(of run: Census.Run.ID, named name: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.lower().eq(name) && $0.id.in(Census.Run.Member.revisions(in: run)) }
        }
    }
#endif

#if SQL
    extension Census.Revision.Record {
        public static func members(of run: Census.Run.ID) -> some SQL::SQL.Statement<(Int, String, String, String?, Int, Bool)> {
            Self.join(Census.Run.Member.all) { $0.id.eq($1.revision) && $1.run.eq(run.underlying) }
                .select { revision, _ in (revision.id, revision.repository, revision.head, revision.class, revision.reader, revision.dirty) }
        }
    }
#endif
