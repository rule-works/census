#if SQL
    public import Census
    public import SQL

    extension Census.Testing {
        public enum Below: SQL::SQL.Alias {}
    }
#endif
