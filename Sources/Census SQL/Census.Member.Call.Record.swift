#if SQL
    public import Census
    import Package
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged
    import Text

    extension Census.Member.Call {
        @Table("memberCalls")
        public struct Record: SQL::SQL.Table, Hashable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let name: String

            public init(_ call: Census.Member.Call, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                self.package = call.package.underlying
                self.target = call.target.underlying
                self.name = call.name
            }
        }
    }

    extension Census.Member.Call.Record {
        public static func of(_ revision: Int) -> SQL::SQL.Where<Self> {
            Self.where { $0.revision.eq(revision) }
        }

        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }
#endif
