#if SQL
    import Cardinal
    public import Census
    import Package
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged
    import Text

    extension Census.Member.Use {
        @Table("memberUses")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let name: String
            public let count: Int

            public init(_ use: Census.Member.Use, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                self.package = use.package.underlying
                self.target = use.target.underlying
                self.name = use.name
                self.count = Int(clamping: use.count)
            }
        }
    }

    extension Census.Member.Use.Record {
        public var fact: Census.Member.Use? {
            return .init(package: .init(package), target: .init(target), name: name, count: Census.Stored.count(count))
        }

        public static func of(_ revision: Int) -> SQL::SQL.Where<Self> {
            Self.where { $0.revision.eq(revision) }
        }

        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }
#endif
