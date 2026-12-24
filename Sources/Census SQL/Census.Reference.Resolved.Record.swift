#if SQL
    public import Census
    import Package
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged
    import Text

    extension Census.Reference.Resolved {
        @Table("resolvedReferences")
        public struct Record: SQL::SQL.Table, Hashable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let `from`: String
            public let `type`: String
            public let declaringPackage: String
            public let declaringTarget: String

            public init(_ resolved: Census.Reference.Resolved, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                self.package = resolved.package.underlying
                self.target = resolved.target.underlying
                self.`from` = Census.Stored.list(resolved.from.components)
                self.`type` = Census.Stored.list(resolved.type.components)
                self.declaringPackage = resolved.declaring.package.underlying
                self.declaringTarget = resolved.declaring.target.underlying
            }
        }
    }

    extension Census.Reference.Resolved.Record {
        public static func of(_ revision: Int) -> SQL::SQL.Where<Self> {
            Self.where { $0.revision.eq(revision) }
        }

        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }
#endif
