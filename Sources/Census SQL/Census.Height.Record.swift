#if SQL
    import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Height {
        @Table("runHeights")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let run: Int
            public let package: String
            public let height: Int

            public init(_ height: Census.Height, run: Census.Run.ID) {
                self.run = run.underlying
                self.package = height.package.underlying
                self.height = Int(clamping: height.height)
            }
        }
    }

    extension Census.Height.Record {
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
