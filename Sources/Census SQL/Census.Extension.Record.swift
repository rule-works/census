#if SQL
    import Cardinal
    public import Census
    import Package
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged
    import Text

    extension Census.Extension {
        @Table("extensions")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let extended: String
            public let module: String
            public let conformances: String
            public let requirements: String
            public let surface: Int
            public let nested: Int
            public let condition: String
            public let file: String
            public let line: Int
            public let lastLine: Int

            public init(_ declared: Census.Extension, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                self.package = declared.package.underlying
                self.target = declared.target.underlying
                self.extended = Census.Stored.list(declared.extended.components)
                self.module = declared.module
                self.conformances = Census.Stored.list(declared.conformances)
                self.requirements = declared.requirements
                self.surface = Int(clamping: declared.surface)
                self.nested = Int(clamping: declared.nested)
                self.condition = declared.condition
                self.file = declared.file.string
                self.line = Int(clamping: declared.line.underlying)
                self.lastLine = Int(clamping: declared.lastLine.underlying)
            }
        }
    }

    extension Census.Extension.Record {
        public var fact: Census.Extension? {
            guard let file = Census.Stored.path(file), let line = Census.Stored.line(line), let lastLine = Census.Stored.line(lastLine) else { return nil }
            return .init(
                package: .init(package),
                target: .init(target),
                extended: .init(Census.Stored.strings(extended)),
                module: module,
                conformances: Census.Stored.strings(conformances),
                requirements: requirements,
                surface: Census.Stored.count(surface),
                nested: Census.Stored.count(nested),
                condition: condition,
                file: file,
                line: line,
                lastLine: lastLine
            )
        }

        public static func of(_ revision: Int) -> SQL::SQL.Where<Self> {
            Self.where { $0.revision.eq(revision) }
        }

        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }
#endif
