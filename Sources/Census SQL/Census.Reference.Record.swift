#if SQL
    import Cardinal
    public import Census
    import Package
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged
    import Text

    extension Census.Reference {
        @Table("typeReferences")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let `from`: String
            public let member: String
            public let module: String
            public let chain: String
            public let position: String
            public let isGeneric: Bool
            public let count: Int

            public init(_ reference: Census.Reference, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                self.package = reference.package.underlying
                self.target = reference.target.underlying
                self.`from` = Census.Stored.list(reference.from.components)
                self.member = reference.member
                self.module = reference.written.module
                self.chain = Census.Stored.list(reference.written.chain.components)
                self.position = reference.position.rawValue
                self.isGeneric = reference.isGeneric
                self.count = Int(clamping: reference.count)
            }
        }
    }

    extension Census.Reference.Record {
        public var fact: Census.Reference? {
            guard let position = Census.Reference.Position(rawValue: position) else { return nil }
            return .init(
                package: .init(package),
                target: .init(target),
                from: .init(Census.Stored.strings(from)),
                member: member,
                written: .init(module: module, chain: .init(Census.Stored.strings(chain))),
                position: position,
                isGeneric: isGeneric,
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
