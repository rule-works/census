#if SQL
    public import Census
    public import SQL

    extension Census.Check {
        public enum Later: SQL::SQL.Alias {}
    }
#endif
