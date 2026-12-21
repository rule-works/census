#if SQL
    public import Census
    public import SQL

    extension Census.Sweep {
        public enum Other: SQL::SQL.Alias {}
    }
#endif
