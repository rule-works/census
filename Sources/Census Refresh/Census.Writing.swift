#if Refresh
    public import Census
    import Census_Store
    import GitHub
    public import ISO_9075_Call_Level_Interface
    public import Time

    extension Census.Writing {
        public init<Database: ISO.`9075`.Database>(
            _ database: Database,
            refresh: Census.Refresh? = nil,
            now: @escaping @Sendable () -> Time.Instant,
            say: @escaping @Sendable (Swift.String) -> Swift.Void
        ) {
            self.init(
                state: { statements, placing, renames throws(Census.Writing.Fault) in
                    do throws(ISO.`9075`.Error) {
                        let stated =
                            if let refresh {
                                try await refresh.state(statements, placing: placing, renaming: renames, at: now())
                            } else {
                                try await Census.Store(database).state(statements, placing: placing, renaming: renames, at: now())
                            }
                        return stated.map { Swift.Int(clamping: $0) }
                    } catch {
                        throw Census.Writing.Fault(error, in: "census_state", say: say)
                    }
                },
                judge: { verdicts throws(Census.Writing.Fault) in
                    do throws(ISO.`9075`.Error) {
                        return Swift.Int(clamping: try await Census.Store(database).judge(verdicts, at: now()))
                    } catch {
                        throw Census.Writing.Fault(error, in: "census_verdict", say: say)
                    }
                }
            )
        }
    }
#endif
