#if SQL
    import Cardinal
    public import Census
    public import SQL

    extension Census.Allocation.Growth.Record.Definition {
        public var superlinear: some SQL::SQL.Query.Expression<Swift.Bool> {
            let floorCalls = Swift.Int(clamping: Census.Allocation.Growth.floor.calls)
            let floorBytes = Swift.Int(clamping: Census.Allocation.Growth.floor.bytes)
            return (doubledCalls > calls * 2 + calls / 2 && doubledCalls > floorCalls * 2 + floorCalls / 2)
                || (twiceBytes > bytes * 2 + bytes / 2 && twiceBytes > floorBytes * 2 + floorBytes / 2)
        }

        public var growing: some SQL::SQL.Query.Expression<Swift.Bool> {
            let floorCalls = Swift.Int(clamping: Census.Allocation.Growth.floor.calls)
            let floorBytes = Swift.Int(clamping: Census.Allocation.Growth.floor.bytes)
            return (doubledCalls > calls + calls / 4 && doubledCalls > floorCalls + floorCalls / 4)
                || (twiceBytes > bytes + bytes / 4 && twiceBytes > floorBytes + floorBytes / 4)
        }

        public var exceeds: some SQL::SQL.Query.Expression<Swift.Bool> {
            budget.isNot(nil) && twiceBytes > (budget ?? Swift.Int.max)
        }
    }
#endif
