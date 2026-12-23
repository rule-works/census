#if SQL
    public import Census
    import Git
    public import SQL
    import SQL_Macros
    public import Tagged
    public import Time

    extension Census.Interface.Tag {
        @Table("interfaceTags")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let tag: String
            public let head: String
            public let platform: String
            public let run: String
            public let at: Time.Instant

            public init(_ interface: Census.Interface, tag: String) {
                repository = interface.repository.underlying.lowercased()
                self.tag = tag
                head = interface.head.rawValue
                platform = interface.platform
                run = interface.run
                at = interface.at
            }
        }
    }

    extension SQL.Where where From == Census.Interface.Tag.Record {
        public func of(_ repositories: [Census.Repository.ID]) -> Self {
            self.where { $0.repository.in(repositories.map { $0.underlying.lowercased() }) }
        }

        public func on(_ platform: String) -> Self { self.where { $0.platform.eq(platform) } }

        public func later(than moment: Time.Instant) -> Self { self.where { $0.at.gt(moment) } }

        public func compared() -> Self {
            self.where { tag in
                Census.Interface.Record.where { $0.repository.eq(tag.repository) && $0.platform.eq(tag.platform) }.exists()
            }
        }
    }
#endif
