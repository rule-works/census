#if Store && Rules
    import Cardinal
    import Census
    import Census_Store
    import Git
    import ISO_9075_Call_Level_Interface
    import Tagged
    import Time

    extension Census.Laws {
        static func tests<Database: ISO.`9075`.Database>(
            of store: Census.Store<Database>
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect(_ law: String, _ actual: [String], _ expected: [String]) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let rho: Census.Repository.ID = "stack/rho"
            func record(_ commit: UInt, day: Int64, _ unmet: Cardinal, bodies: Int) async throws(ISO.`9075`.Error) -> String {
                let testing = Census.Testing(
                    repository: rho,
                    head: .invented(commit),
                    platform: "linux",
                    run: "https://invented.example/tests/\(day)",
                    at: .init(secondsSinceUnixEpoch: 1_795_000_000 + day * 86_400),
                    counts: [.init(rule: .met, findings: unmet), .init(rule: .paired, findings: 0), .init(rule: .snapshot, findings: 0)],
                    bodies: (0..<bodies).map { .init(name: "adds \($0)", file: "Tests/Rho Tests/Rho Tests.swift", line: 4, digest: "\($0)") }
                )
                return "\(Int(clamping: try await store.record(testing)))"
            }
            func held() async throws(ISO.`9075`.Error) -> [String] {
                (try await store.tests(repository: rho)?.heads ?? []).map { head in
                    "\(head.head.description.suffix(3)) " + head.counts.map { "\($0.rule) \(Int(clamping: $0.findings))" }.joined(separator: " ")
                }
            }
            expect("a repository whose tests were not read has no counts", try await held(), [])
            expect("the counts of a head come with its test bodies", [try await record(0x501, day: 0, 3, bodies: 2)], ["2"])
            expect("a rule without a finding is counted as zero", try await held(), ["501 J1 3 J2 0 J3 0"])
            expect("a later head keeps the bodies of its own tests", [try await record(0x502, day: 2, 1, bodies: 1)], ["1"])
            expect("the counts of each head are held, newest first", try await held(), ["502 J1 1 J2 0 J3 0", "501 J1 3 J2 0 J3 0"])
            expect("an earlier head read later leaves the newest bodies as they are", [try await record(0x503, day: 1, 2, bodies: 5)], ["0"])
            expect("an earlier head read later stands in its place", try await held(), ["502 J1 1 J2 0 J3 0", "503 J1 2 J2 0 J3 0", "501 J1 3 J2 0 J3 0"])
            _ = try await record(0x502, day: 3, 0, bodies: 1)
            expect("a head read again has the newest count alone", try await held(), ["502 J1 0 J2 0 J3 0", "503 J1 2 J2 0 J3 0", "501 J1 3 J2 0 J3 0"])
            _ = try await record(0x504, day: 92, 0, bodies: 1)
            expect("counts older than 90 days go", try await held(), ["504 J1 0 J2 0 J3 0", "502 J1 0 J2 0 J3 0"])
            return violations
        }
    }
#endif
