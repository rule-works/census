#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Parts {
        @Table("partedTargets")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let parts: String

            public init(_ parts: Census.Parts, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                package = parts.package.underlying
                target = parts.target.underlying
                self.parts = Census.Parts.described(parts)
            }
        }
    }

    extension Census.Parts.Record {
        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }
#endif
