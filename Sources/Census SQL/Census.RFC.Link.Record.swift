#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.RFC.Link {
        @Table("documentLinks")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let document: Int
            public let relation: String
            public let later: Int

            public init(_ link: Census.RFC.Link) {
                document = link.document.number
                relation = link.relation.rawValue
                later = link.later.number
            }
        }
    }

    extension Census.RFC.Link {
        public init?(_ record: Record) {
            guard let relation = Census.RFC.Relation(rawValue: record.relation) else { return nil }
            self.init(document: .init(record.document), relation: relation, later: .init(record.later))
        }
    }

    extension SQL.Where where From == Census.RFC.Link.Record {
        public func of(_ documents: [Census.RFC]) -> Self {
            self.where { $0.document.in(documents.map(\.number)) }
        }

        public func replaced() -> Self {
            self.where { $0.relation.eq(Census.RFC.Relation.replaced.rawValue) }
        }
    }

    extension Census.RFC.Link.Record {
        public static var removal: SQL::SQL.DeleteOf<Self> {
            Self.delete()
        }
    }
#endif
