#if SQL
    import Cardinal
    public import Census
    import Git
    public import SQL
    import SQL_Macros
    import Tagged

    extension Census.Testing.Body {
        // UNFROZEN: A row of a table whose columns are still being designed.
        @Table("testBodies")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let file: String
            public let line: Int
            public let name: String
            public let digest: String

            public init(_ body: Census.Testing.Body, of repository: Census.Repository.ID) {
                self.repository = repository.underlying.lowercased()
                file = body.file.rawValue
                line = Int(clamping: body.line)
                name = body.name
                digest = body.digest.underlying
            }
        }
    }

    extension Census.Testing.Place {
        public init?(stored name: String, in repository: Census.Repository.ID, file: String, line: Int) {
            guard let file = Git.Path(rawValue: file), let line = UInt(exactly: line) else { return nil }
            self.init(repository: repository, name: name, file: file, line: Cardinal(line))
        }
    }

    extension Census.Testing.Body.Record {
        public static func of(_ repository: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.eq(repository) }
        }

        public static func shared(
            by repository: String,
            with below: [String]
        ) -> some SQL::SQL.Statement<(String, String, Int, String, String, String, Int)> {
            Self.where { $0.repository.eq(repository) }
                .join(Self.all.as(Census.Testing.Below.self)) { own, other in
                    other.digest.eq(own.digest) && other.repository.in(below)
                }
                .order { own, other in (own.file, own.line, other.repository, other.file, other.line) }
                .select { own, other in (own.name, own.file, own.line, other.repository, other.name, other.file, other.line) }
        }
    }
#endif
