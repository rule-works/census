#if SQL
    public import Census
    public import SQL

    extension Census.Signal {
        public enum Earlier: SQL::SQL.Alias {}
    }
#endif
