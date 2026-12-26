#if SQL
    public import Census
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Mention {
        // UNFROZEN: A row of a table whose columns are still being designed.
        @Table("mentionFiles")
        public struct File: SQL::SQL.Table, Hashable, Sendable {
            public let id: Int
            public let revision: Int
            public let package: String
            public let target: String
            public let file: String

            public init(of mention: Census.Mention, revision: Census.Revision.ID, id: Int) {
                self.id = id
                self.revision = revision.underlying
                package = mention.package.underlying
                target = mention.target.underlying
                file = mention.file.string
            }
        }
    }

    extension Census.Mention.File {
        public static var latest: some SQL::SQL.Statement<Int?> {
            Self.select { $0.id.max() }
        }
    }

    extension SQL::SQL.Where where From == Census.Mention.File {
        public func of(_ revisions: [Int]) -> Self {
            self.where { $0.revision.in(revisions) }
        }
    }
#endif
