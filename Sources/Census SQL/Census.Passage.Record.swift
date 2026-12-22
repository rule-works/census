#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Passage {
        @Table("bodyPassages")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let declaration: String
            public let kind: String
            public let digest: String

            public init(_ passage: Census.Passage, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                package = passage.package.underlying
                target = passage.target.underlying
                declaration = passage.declaration
                kind = passage.kind.rawValue
                digest = passage.digest.underlying
            }
        }
    }

    extension Census.Passage.Record {
        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }
#endif
