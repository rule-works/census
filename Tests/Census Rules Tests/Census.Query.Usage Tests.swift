#if Store && Rules
    import Census
    import Census_Rules
    import Census_Store
    import Census_Test_Support
    import File_System
    import SQLite
    import SQLite_SQL
    import Tagged
    import Testing

    @Suite struct `Census.Query.Usage Tests` {
        static let editions: [[Int: Int]] = [[:], [7: 1], [7: 1, 0: 1], [7: 2, 0: 1, 23: 1], [7: 2, 0: 1, 23: 1, 12: 1, 16: 1]]

        static func written(_ findings: [Census.Finding]) -> [String] {
            findings.map { finding in
                let move = finding.move.map { "\($0.declaration) | \($0.file.map { "\($0)" } ?? ""):\($0.line) | \($0.replacement) | \($0.users) | \($0.level)" } ?? ""
                return "\(finding.rule) | \(finding.package) | \(finding.detail) | \(move)"
            }
            .sorted()
        }

        @Test func `the findings of an invented fleet, and of each run after it, are the recorded ones`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            var fleet = Census.Laws.Fleet(40)
            var lines: [String] = []
            for (step, editions) in Self.editions.enumerated() {
                fleet.editions = editions
                _ = try await Census.Store(database).ingest(fleet.reading(at: step))
                lines.append("run \(step)")
                lines += Self.written(try await Census.Rules(database).findings(of: Census.Rule.usage))
            }
            let recorded = try #require(Self.text(at: File.Path("\(Self.root)/Tests/Census Rules Tests/__Snapshots__/usage.txt")))
            #expect(lines == recorded.split(separator: "\n").map(String.init))
        }

        @Test func `a run that changed, lost or gained repositories is judged as if it were read afresh, and one it does not reach is not judged again`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            var kept = Census.Usage.Index()
            let runs = Self.editions.map { (count: 40, editions: $0) } + [(count: 33, editions: [:]), (count: 40, editions: [3: 1])]
            for (step, run) in runs.enumerated() {
                var fleet = Census.Laws.Fleet(run.count)
                fleet.editions = run.editions
                _ = try await Census.Store(database).ingest(fleet.reading(at: step))
                kept = try #require(try await Census.Rules(database).usage(from: kept)).index
                let fresh = try #require(try await Census.Rules(database).usage()).index
                #expect(Self.written(kept.findings(of: Census.Rule.usage)) == Self.written(fresh.findings(of: Census.Rule.usage)))
                #expect(fresh.judged.count == run.count)
                if step == 1 { #expect(kept.judged.count < 40 && kept.judged.contains("stack/part7")) }
            }
            kept = try #require(try await Census.Rules(database).usage(from: kept)).index
            #expect(kept.judged.isEmpty)
        }

        static var root: String {
            #filePath.split(omittingEmptySubsequences: false) { $0 == "/" || $0 == "\\" }.dropLast(3).joined(separator: "/")
        }

        static func text(at path: File.Path) -> String? {
            do throws(Either<File.System.Read.Full.Error, Never>) {
                return try File(path).read.full { view in
                    var storage: [UInt8] = []
                    storage.reserveCapacity(view.count)
                    for index in view.indices { storage.append(view[index].bitPattern) }
                    return String(decoding: storage, as: UTF8.self)
                }
            } catch {
                return nil
            }
        }
    }
#endif
