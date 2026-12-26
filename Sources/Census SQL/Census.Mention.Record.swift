#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    import Text

    extension Census.Mention {
        // UNFROZEN: A row of a table whose columns are still being designed.
        @Table("mentions")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let file: Int
            public let name: String
            public let lines: String

            public init(_ mention: Census.Mention, file: Int) {
                self.file = file
                name = mention.name
                lines = mention.lines.map { Swift.String($0.underlying) }.joined(separator: ",")
            }
        }
    }

    extension Census.Mention.Record {
        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.file.in(Census.Mention.File.all.of(revisions).select { $0.id }) }.delete()
        }

        public static func of(_ revision: Int) -> some SQL::SQL.Statement<(Census.Mention.File, Self)> {
            Census.Mention.File.all.of([revision])
                .join(Self.all) { file, mention in mention.file.eq(file.id) }
                .select { file, mention in (file, mention) }
        }

        public func fact(in file: Census.Mention.File) -> Census.Mention? {
            guard let path = Census.Stored.path(file.file) else { return nil }
            let read = lines.split(separator: ",").compactMap { Swift.Int($0).flatMap(Census.Stored.line) }
            return .init(package: .init(file.package), target: .init(file.target), file: path, name: name, lines: read)
        }
    }
#endif
