#if os(Linux)
    import Cardinal
    import Census
    import Census_Rules
    import Census_Store
    import Census_Test_Support
    import File_System
    import File_System_Test_Support
    import Process
    import Process_Current
    import SQLite
    import SQLite_SQL
    import Testing

    @Suite struct `Census.Usage.Index Tests` {
        @Test func `a pass over a whole fleet never holds the rows of more than one repository`() async throws {
            try await File.Directory.temporary { scratch in
                let path = "\(scratch.path.string)/census.sqlite"
                let database = try SQLite.Database(path: File.Path(path))
                try await Census.Store(database).install()
                _ = try await Census.Store(database).ingest(Census.Laws.Fleet(100, repeating: 40).reading(at: 0))
                database.close()
                await #expect(processExitsWith: .success) { [path = path as String] in
                    let database = try SQLite.Database(path: File.Path(path))
                    _ = try await Census.Store(database).newest()
                    let before = try #require(Process.Usage.current?.peak)
                    _ = try #require(try await Census.Rules(database).usage())
                    let after = try #require(Process.Usage.current?.peak)
                    let grown = Int(clamping: UInt(after)) - Int(clamping: UInt(before))
                    try #require(grown < 30 << 20, "the pass took \(grown >> 10) KiB more")
                }
            }
        }
    }
#endif
