#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Using: Sendable {
            public let revision: Census.Revision.ID

            public init(revision: Census.Revision.ID) {
                self.revision = revision
            }
        }
    }

    extension Census.Query.Using: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Usage.Facts {
            .init(
                targets: try Census.Usage.Row.targets(of: revision).fetch.all(connection, maximum: Census.Bound.run),
                declarations: try Census.Usage.Row.declarations(of: revision).fetch.all(connection, maximum: Census.Bound.run),
                members: try Census.Usage.Row.members(of: revision).fetch.all(connection, maximum: Census.Bound.run),
                extensions: try Census.Usage.Row.extensions(of: revision).fetch.all(connection, maximum: Census.Bound.run),
                uses: try Census.Usage.Row.uses(of: revision).fetch.all(connection, maximum: Census.Bound.run),
                calls: try Census.Usage.Row.calls(of: revision).fetch.all(connection, maximum: Census.Bound.run),
                references: try Census.Usage.Row.references(of: revision).fetch.all(connection, maximum: Census.Bound.run),
                mentions: try Census.Usage.Row.mentions(of: revision).fetch.all(connection, maximum: Census.Bound.run)
            )
        }
    }
#endif
