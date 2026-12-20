#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Copy {
        @Table("bodyDigests")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let declaration: String
            public let digest: String

            public init(_ copy: Census.Copy, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                package = copy.package.underlying
                target = copy.target.underlying
                declaration = copy.declaration
                digest = copy.digest.underlying
            }
        }
    }

    extension Census.Copy.Record {
        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }
#endif
