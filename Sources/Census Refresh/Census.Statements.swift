#if Refresh
    import Cardinal
    public import Census
    import Census_Store
    import GitHub_API
    public import ISO_9075_Call_Level_Interface
    public import Time

    extension Census.Statements {
        public init<Database: ISO.`9075`.Database>(
            _ database: Database,
            refresh: Census.Refresh? = nil,
            now: @escaping @Sendable () -> Time.Instant,
            say: @escaping @Sendable (Swift.String) -> Swift.Void
        ) {
            self.init(
                state: { input throws(Census.Statements.Refusal) in
                    let rows = input.repositories
                    guard !rows.isEmpty else { throw .init("repositories names none") }
                    let changes = try rows.map { row throws(Census.Statements.Refusal) in (row.repository, try Census.Repository.Statement.Change(row)) }
                    let placing = rows.compactMap { Census.Placement.Change($0) }
                    let renames = rows.compactMap { Census.Placement.Rename($0) }
                    let stated: Swift.Result<Cardinal, Census.Repository.Statement.Refusal>
                    do throws(ISO.`9075`.Error) {
                        stated =
                            if let refresh {
                                try await refresh.state(changes, placing: placing, renaming: renames, at: now())
                            } else {
                                try await Census.Store(database).state(changes, placing: placing, renaming: renames, at: now())
                            }
                    } catch {
                        throw Census.Statements.Refusal(error, writing: "census's inventory", in: "census_state", say: say)
                    }
                    switch stated {
                    case .success(let count): return .init(stated: count)
                    case .failure(let refusal): throw .init("\(refusal)")
                    }
                },
                judge: { input throws(Census.Statements.Refusal) in
                    guard !input.verdicts.isEmpty else { throw .init("verdicts names none") }
                    let verdicts = try input.verdicts.enumerated().map { index, row throws(Census.Statements.Refusal) in
                        do throws(Census.Statements.Refusal) {
                            return try Census.Verdict(row)
                        } catch {
                            throw .init("verdict \(index): \(error)")
                        }
                    }
                    do throws(ISO.`9075`.Error) {
                        return .init(stated: try await Census.Store(database).judge(verdicts, at: now()))
                    } catch {
                        throw Census.Statements.Refusal(error, writing: "census's verdicts", in: "census_verdict", say: say)
                    }
                },
                launched: { input throws(Census.Statements.Refusal) in
                    do throws(ISO.`9075`.Error) {
                        let at = try await Census.Store(database).launched(input.repository)
                        return .init(repository: input.repository, launched: at != nil, at: at)
                    } catch {
                        say("census_launched: census could not be read: \(error)")
                        throw .init(kind: .passing, reason: "census could not be read just now; try again")
                    }
                }
            )
        }
    }
#endif
