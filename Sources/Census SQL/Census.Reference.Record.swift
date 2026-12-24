#if SQL
    public import Census
    import Package
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged
    import Text

    extension Census.Reference {
        @Table("typeReferences")
        public struct Record: SQL::SQL.Table, Hashable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let `from`: String
            public let chain: String

            public init(_ reference: Census.Reference, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                self.package = reference.package.underlying
                self.target = reference.target.underlying
                self.`from` = Census.Stored.list(reference.from.components)
                self.chain = Census.Stored.list(reference.written.chain.components)
            }
        }
    }

    extension Census.Reference.Record {
        public static func of(_ revision: Int) -> SQL::SQL.Where<Self> {
            Self.where { $0.revision.eq(revision) }
        }

        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }
#endif
