#if SQL
    public import Census
    public import SQL

    extension Census.Traits {
        public enum Unconditioned: SQL::SQL.Alias {}
    }
#endif
