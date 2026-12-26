#if SQL
    import Cardinal
    public import Census
    import Package
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged
    import Text

    extension Census.Member {
        @Table("members")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let owner: String
            public let isInExtension: Bool
            public let kind: String
            public let name: String
            public let access: String
            public let isStatic: Bool
            public let isMutating: Bool
            public let isAsync: Bool
            public let thrown: String
            public let generics: String
            public let parameters: String
            public let names: String
            public let defaults: String
            public let result: String
            public let isStored: Bool
            public let hasLogic: Bool
            public let isWrittenOut: Bool
            public let isLiteral: Bool
            public let digest: String
            public let condition: String
            public let file: String
            public let line: Int
            public let lastLine: Int
            public let passes: String
            public let isSynthesizable: Bool?

            public init(_ member: Census.Member, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                self.package = member.package.underlying
                self.target = member.target.underlying
                self.owner = Census.Stored.list(member.owner.components)
                self.isInExtension = member.isInExtension
                self.kind = member.kind.rawValue
                self.name = member.name
                self.access = member.access.rawValue
                self.isStatic = member.isStatic
                self.isMutating = member.isMutating
                self.isAsync = member.isAsync
                self.thrown = member.thrown
                self.generics = Census.Stored.list(member.generics)
                self.parameters = Census.Stored.list(member.parameters)
                self.names = Census.Stored.list(member.names)
                self.defaults = Census.Stored.list(member.defaults)
                self.result = member.result
                self.isStored = member.isStored
                self.hasLogic = member.hasLogic
                self.isWrittenOut = member.isWrittenOut
                self.isLiteral = member.isLiteral
                self.digest = member.digest.underlying
                self.condition = member.condition
                self.file = member.file.string
                self.line = Int(clamping: member.line.underlying)
                self.lastLine = Int(clamping: member.lastLine.underlying)
                self.passes = member.passes
                self.isSynthesizable = member.isSynthesizable
            }
        }
    }

    extension Census.Member.Record {
        public var fact: Census.Member? {
            guard let kind = Census.Member.Kind(rawValue: kind), let access = Census.Access(rawValue: access), let file = Census.Stored.path(file),
                let line = Census.Stored.line(line), let lastLine = Census.Stored.line(lastLine)
            else { return nil }
            return .init(
                package: .init(package),
                target: .init(target),
                owner: .init(Census.Stored.strings(owner)),
                isInExtension: isInExtension,
                kind: kind,
                name: name,
                access: access,
                isStatic: isStatic,
                isMutating: isMutating,
                isAsync: isAsync,
                thrown: thrown,
                generics: Census.Stored.strings(generics),
                parameters: Census.Stored.strings(parameters),
                names: Census.Stored.strings(names),
                defaults: Census.Stored.strings(defaults),
                result: result,
                isStored: isStored,
                hasLogic: hasLogic,
                isWrittenOut: isWrittenOut,
                isLiteral: isLiteral,
                digest: .init(digest),
                condition: condition,
                file: file,
                line: line,
                lastLine: lastLine,
                passes: passes,
                isSynthesizable: isSynthesizable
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
