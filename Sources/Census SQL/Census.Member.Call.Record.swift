#if SQL
    import Cardinal
    public import Census
    import Package
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged
    import Text

    extension Census.Member.Call {
        @Table("memberCalls")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let `from`: String
            public let member: String
            public let name: String
            public let file: String
            public let count: Int
            public let type: String

            public init(_ call: Census.Member.Call, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                self.package = call.package.underlying
                self.target = call.target.underlying
                self.`from` = Census.Stored.list(call.from.components)
                self.member = call.member
                self.name = call.name
                self.file = call.file.string
                self.count = Int(clamping: call.count)
                self.type = call.type
            }
        }
    }

    extension Census.Member.Call.Record {
        public var fact: Census.Member.Call? {
            guard let file = Census.Stored.path(file) else { return nil }
            return .init(
                package: .init(package),
                target: .init(target),
                from: .init(Census.Stored.strings(from)),
                member: member,
                name: name,
                type: type,
                file: file,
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
