#if SQL
    import Cardinal
    public import Census
    import Package
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged
    import Text

    extension Census.Reference.Resolved {
        @Table("resolvedReferences")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let `from`: String
            public let member: String
            public let position: String
            public let `type`: String
            public let declaringPackage: String
            public let declaringTarget: String
            public let isAmbiguous: Bool
            public let count: Int

            public init(_ resolved: Census.Reference.Resolved, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                self.package = resolved.package.underlying
                self.target = resolved.target.underlying
                self.`from` = Census.Stored.list(resolved.from.components)
                self.member = resolved.member
                self.position = resolved.position.rawValue
                self.`type` = Census.Stored.list(resolved.type.components)
                self.declaringPackage = resolved.declaring.package.underlying
                self.declaringTarget = resolved.declaring.target.underlying
                self.isAmbiguous = resolved.isAmbiguous
                self.count = Int(clamping: resolved.count)
            }
        }
    }

    extension Census.Reference.Resolved.Record {
        public var fact: Census.Reference.Resolved? {
            guard let position = Census.Reference.Position(rawValue: position) else { return nil }
            return .init(
                package: .init(package),
                target: .init(target),
                from: .init(Census.Stored.strings(from)),
                member: member,
                position: position,
                type: .init(Census.Stored.strings(type)),
                declaring: .init(package: .init(declaringPackage), target: .init(declaringTarget)),
                isAmbiguous: isAmbiguous,
                count: Census.Stored.count(count)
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
