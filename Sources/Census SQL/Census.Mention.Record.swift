#if SQL
    public import Census
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged
    import Text

    extension Census.Mention {
        // UNFROZEN: A row of a table whose columns are still being designed.
        @Table("mentions")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let file: String
            public let name: String
            public let lines: String

            public init(_ mention: Census.Mention, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                package = mention.package.underlying
                target = mention.target.underlying
                file = mention.file.string
                name = mention.name
                lines = mention.lines.map { Swift.String($0.underlying) }.joined(separator: ",")
            }
        }
    }

    extension Census.Mention.Record {
        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }
#endif
