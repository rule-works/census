#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Interface.Shift {
        @Table("interfaceShifts")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let at: Time.Instant
            public let module: String
            public let kind: String
            public let name: String
            public let declaration: String
            public let count: Int

            public init(_ shift: Census.Interface.Shift, of repository: Census.Repository.ID, at: Time.Instant) {
                self.repository = repository.underlying.lowercased()
                self.at = at
                module = shift.entry.module
                kind = shift.entry.kind
                name = shift.entry.name
                declaration = shift.entry.declaration
                count = shift.count
            }
        }
    }

    extension Census.Interface.Shift {
        public init(_ net: Net) {
            self.init(entry: .init(module: net.module, kind: net.kind, name: net.name, declaration: net.declaration), count: net.count)
        }
    }

    extension SQL.Where where From == Census.Interface.Shift.Record {
        public func of(_ repository: Census.Repository.ID) -> Self { self.where { $0.repository.eq(repository.underlying.lowercased()) } }

        public func since(_ moment: Time.Instant) -> Self { self.where { $0.at.gte(moment) } }

        public func before(_ moment: Time.Instant) -> Self { self.where { $0.at.lt(moment) } }

        public func net() -> SQL::SQL.Select<Census.Interface.Shift.Net, From, ()> {
            group { ($0.module, $0.kind, $0.name, $0.declaration) }
                .having { ($0.count.sum() ?? 0).neq(0) }
                .order { ($0.module, $0.name, $0.kind, $0.declaration) }
                .select { shift in
                    let count: some SQL::SQL.Query.Expression<Int> = shift.count.sum() ?? 0
                    return Census.Interface.Shift.Net.Columns(
                        module: shift.module,
                        kind: shift.kind,
                        name: shift.name,
                        declaration: shift.declaration,
                        count: count
                    )
                }
        }
    }

    extension Census.Interface.Shift.Record {
        public static func renaming(_ repositories: [Swift.String], to current: Swift.String) -> SQL::SQL.UpdateOf<Self> {
            Self.where { $0.repository.in(repositories) }.update { $0.repository = current }
        }
    }
#endif
