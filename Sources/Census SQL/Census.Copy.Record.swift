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
            public let words: String

            public init(_ copy: Census.Copy, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                package = copy.package.underlying
                target = copy.target.underlying
                declaration = copy.declaration
                digest = copy.digest.underlying
                words = Census.Stored.list(copy.words)
            }
        }
    }

    extension Census.Copy.Record {
        public var fact: Census.Copy {
            .init(
                package: .init(package),
                target: .init(target),
                declaration: declaration,
                digest: .init(digest),
                words: Census.Stored.strings(words)
            )
        }

        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }
#endif
