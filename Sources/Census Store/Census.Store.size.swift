#if Store
    public import Cardinal
    public import Census
    import ISO_9075_3

    extension Census.Store {
        public func size() async -> Cardinal? {
            do throws(ISO.`9075`.`3`.Error) {
                return try await database.read { connection throws(ISO.`9075`.`3`.Error) in try Self.size(connection) }
            } catch {
                return nil
            }
        }

        public func storage() async -> Census.Storage? {
            do throws(ISO.`9075`.`3`.Error) {
                return try await database.read { connection throws(ISO.`9075`.`3`.Error) -> Census.Storage? in
                    guard let bytes = try Self.size(connection) else { return nil }
                    let tables = try connection.fetchAll(
                        """
                        SELECT relname::text, pg_total_relation_size(relid), n_live_tup, n_dead_tup FROM pg_stat_user_tables
                        WHERE schemaname = 'census' ORDER BY 2 DESC, 1
                        """
                    ) { row throws(ISO.`9075`.`3`.Error) -> Census.Storage.Table? in
                        guard
                            case .text(let name) = try row.value(at: 0), let bytes = Self.count(try row.value(at: 1)),
                            let rows = Self.count(try row.value(at: 2)), let dead = Self.count(try row.value(at: 3))
                        else { return nil }
                        return Census.Storage.Table(name: name, bytes: bytes, rows: rows, dead: dead)
                    }
                    return Census.Storage(bytes: bytes, bound: Census.Storage.bound, tables: tables.compactMap { $0 })
                }
            } catch {
                return nil
            }
        }

        static func size(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Cardinal? {
            let values = try connection.fetchAll("SELECT pg_database_size(current_database())") { row throws(ISO.`9075`.`3`.Error) in
                try row.value(at: 0)
            }
            return count(values.first)
        }

        static func count(_ value: ISO.`9075`.`2`.Value?) -> Cardinal? {
            guard case .int(let number) = value, let count = Swift.UInt(exactly: number) else { return nil }
            return Cardinal(count)
        }
    }
#endif
