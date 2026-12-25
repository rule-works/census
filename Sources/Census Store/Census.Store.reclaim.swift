#if Store
    public import Census
    public import Cardinal
    public import ISO_9075_3

    extension Census.Store {
        public func reclaim(keeping count: Cardinal) async throws(ISO.`9075`.`3`.Error) {
            try await clean(keeping: count)
            let tables = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try connection.fetchAll(
                    """
                    SELECT c.oid::regclass::text, (SELECT quote_ident(x.relname) FROM pg_index AS i JOIN pg_class AS x ON x.oid = i.indexrelid
                        JOIN pg_am AS a ON a.oid = x.relam
                        WHERE i.indrelid = c.oid AND i.indisvalid AND i.indpred IS NULL AND a.amname = 'btree'
                        ORDER BY i.indisprimary DESC, x.relname LIMIT 1)
                    FROM pg_class AS c JOIN pg_namespace AS n ON n.oid = c.relnamespace
                    WHERE n.nspname = 'census' AND c.relkind = 'r' AND pg_total_relation_size(c.oid) > 8388608
                    ORDER BY pg_total_relation_size(c.oid), 1
                    """
                ) { row throws(ISO.`9075`.`3`.Error) -> (table: Swift.String, index: Swift.String)? in
                    guard case .text(let table) = try row.value(at: 0), case .text(let index) = try row.value(at: 1) else { return nil }
                    return (table, index)
                }
            }
            for case (let table, let index)? in tables {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    _ = try connection.execute("CLUSTER \(raw: table) USING \(raw: index)")
                    _ = try connection.execute("ALTER TABLE \(raw: table) SET WITHOUT CLUSTER")
                }
            }
        }
    }
#endif
