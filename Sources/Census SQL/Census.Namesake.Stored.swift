#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Namesake {
        @Table("runNamesakes")
        public struct Stored: SQL::SQL.Table, Equatable, Sendable {
            public let run: Int
            public let atom: String
            public let repository: String
            public let path: String
            public let kind: String
            public let sharesShape: Bool

            public init(_ record: Census.Namesake.Record, run: Census.Run.ID) {
                self.run = run.underlying
                atom = record.atom
                repository = record.repository
                path = record.path
                kind = record.kind
                sharesShape = record.sharesShape
            }
        }
    }

    extension Census.Namesake.Stored {
        public var record: Census.Namesake.Record {
            .init(atom: atom, repository: repository, path: path, kind: kind, sharesShape: sharesShape)
        }

        public static func of(_ run: Census.Run.ID) -> SQL::SQL.Where<Self> {
            Self.where { $0.run.eq(run.underlying) }
        }

        public static func removal(of run: Census.Run.ID) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.run.eq(run.underlying) }.delete()
        }

        public static func removal(before oldest: Census.Run.ID) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.run < oldest.underlying }.delete()
        }

        public static var removal: SQL::SQL.DeleteOf<Self> {
            Self.delete()
        }
    }
#endif
