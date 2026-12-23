#if SQL
    public import Census
    public import SQL

    extension Census.Revision {
        public enum Other: SQL::SQL.Alias {}
    }
#endif
