#if SQL
    import Cardinal
    public import Census
    import Package
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged
    import Text

    extension Census.Declaration {
        @Table("writtenDeclarations")
        public struct Written: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let path: String
            public let kind: String
            public let access: String
            public let generics: String
            public let associated: String
            public let cases: Int?
            public let stored: Int
            public let inherits: String
            public let aliased: String
            public let isInExtension: Bool
            public let isFrozen: Bool
            public let staysUnfrozen: Bool
            public let requirements: String
            public let module: String
            public let condition: String
            public let file: String
            public let line: Int
            public let lastLine: Int

            public init(_ declaration: Census.Declaration, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                self.package = declaration.package.underlying
                self.target = declaration.target.underlying
                self.path = Census.Stored.list(declaration.path.components)
                self.kind = declaration.kind.rawValue
                self.access = declaration.access.rawValue
                self.generics = Census.Stored.list(declaration.generics)
                self.associated = Census.Stored.list(declaration.associated)
                self.cases = declaration.cases.map { Int(clamping: $0) }
                self.stored = Int(clamping: declaration.stored)
                self.inherits = Census.Stored.list(declaration.inherits)
                self.aliased = declaration.aliased
                self.isInExtension = declaration.isInExtension
                self.isFrozen = declaration.isFrozen
                self.staysUnfrozen = declaration.staysUnfrozen
                self.requirements = declaration.requirements
                self.module = declaration.module
                self.condition = declaration.condition
                self.file = declaration.file.string
                self.line = Int(clamping: declaration.line.underlying)
                self.lastLine = Int(clamping: declaration.lastLine.underlying)
            }
        }
    }

    extension Census.Declaration.Written {
        public var fact: Census.Declaration? {
            guard let kind = Census.Declaration.Kind(rawValue: kind), let access = Census.Access(rawValue: access), let file = Census.Stored.path(file),
                let line = Census.Stored.line(line), let lastLine = Census.Stored.line(lastLine)
            else { return nil }
            return .init(
                package: .init(package),
                target: .init(target),
                path: .init(Census.Stored.strings(path)),
                kind: kind,
                access: access,
                generics: Census.Stored.strings(generics),
                associated: Census.Stored.strings(associated),
                cases: cases.map(Census.Stored.count),
                stored: Census.Stored.count(stored),
                inherits: Census.Stored.strings(inherits),
                aliased: aliased,
                isInExtension: isInExtension,
                isFrozen: isFrozen,
                staysUnfrozen: staysUnfrozen,
                requirements: requirements,
                module: module,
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
