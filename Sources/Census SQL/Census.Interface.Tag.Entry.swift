#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Interface.Tag {
        @Table("interfaceTagEntries")
        public struct Entry: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let ordinal: Int
            public let module: String
            public let kind: String
            public let name: String
            public let declaration: String

            public init(_ entry: Census.Interface.Entry, of repository: Census.Repository.ID, at ordinal: Cardinal) {
                self.repository = repository.underlying.lowercased()
                self.ordinal = Int(clamping: ordinal)
                module = entry.module
                kind = entry.kind
                name = entry.name
                declaration = entry.declaration
            }
        }
    }

    extension Census.Interface.Entry {
        public init(_ record: Census.Interface.Tag.Entry) {
            self.init(module: record.module, kind: record.kind, name: record.name, declaration: record.declaration)
        }
    }

    extension SQL.Where where From == Census.Interface.Tag.Entry {
        public func of(_ repository: Census.Repository.ID) -> Self { self.where { $0.repository.eq(repository.underlying.lowercased()) } }
    }

    extension Census.Interface.Tag.Entry {
        public static func removal(ofAll repositories: [Swift.String]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.in(repositories) }.delete()
        }

        public static func renaming(_ repositories: [Swift.String], to current: Swift.String) -> SQL::SQL.UpdateOf<Self> {
            Self.where { $0.repository.in(repositories) }.update { $0.repository = current }
        }
    }
#endif
