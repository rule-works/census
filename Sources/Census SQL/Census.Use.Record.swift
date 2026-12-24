#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged

    extension Census.Use {
        @Selection
        public struct Record: Equatable, Sendable {
            public let source: Int
            public let target: Int
            public let within: String
            public let traits: String
            public let tested: Int
            public let product: String
        }
    }

    extension Census.Use {
        public typealias Statement = SQL.Expression<Record>
    }

    extension Census.Use {
        public init(_ record: Record) {
            self.init(
                source: .init(record.source),
                target: .init(record.target),
                within: record.within,
                traits: record.traits.split(whereSeparator: { "[]\",".contains($0) }).map(String.init),
                tested: record.tested != 0,
                product: .init(record.product)
            )
        }
    }
#endif
