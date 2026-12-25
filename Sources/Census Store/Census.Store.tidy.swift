#if Store
    public import Census
    public import ISO_9075_3

    extension Census.Store {
        public func tidy() async throws(ISO.`9075`.`3`.Error) {
            _ = try await database.execute(
                """
                DO $$ DECLARE t regclass; BEGIN
                    FOR t IN SELECT c.oid FROM pg_class AS c JOIN pg_namespace AS n ON n.oid = c.relnamespace
                        WHERE n.nspname = 'census' AND c.relkind = 'r'
                        AND NOT coalesce(c.reloptions, '{}') @> ARRAY['autovacuum_vacuum_threshold=2000']
                    LOOP
                        EXECUTE format('ALTER TABLE %s SET (autovacuum_vacuum_scale_factor = 0, autovacuum_vacuum_threshold = 2000)', t);
                    END LOOP;
                END $$
                """
            )
        }
    }
#endif
