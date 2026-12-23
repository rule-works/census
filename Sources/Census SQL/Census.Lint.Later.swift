#if SQL
    public import Census
    public import SQL

    extension Census.Lint {
        public enum Later: SQL::SQL.Alias {}
    }
#endif
