#if Store && Rules
    import Census
    import Census_Store
    import Git
    import GitHub_API
    import ISO_9075_3
    import Sweep
    import Tagged
    import Time

    extension Census.Laws {
        static func originals<Database: ISO.`9075`.`3`.Database>(on store: Census.Store<Database>) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let fork: Census.Repository.ID = "stack-forks/Owner-Coder"
            let baseline = Git.Object.ID.invented(601)
            let head = Git.Object.ID.invented(602)
            func at(_ seconds: Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }
            func state(_ name: String, _ statement: Census.Repository.Statement) async throws(ISO.`9075`.`3`.Error) {
                guard let slug = GitHub.API.Repository.Slug(name) else { return }
                _ = try await store.state([(slug, .init(stating: statement))], placing: [.init(repository: slug, visibility: .public, archived: false)], at: at(1))
            }
            func record(
                _ kind: Census.Check.Kind,
                _ head: Git.Object.ID,
                _ state: Census.Check.State,
                _ unpassed: [Sweep::Sweep.Unpassed]?,
                at seconds: Int64
            ) async throws(ISO.`9075`.`3`.Error) {
                let run = "https://invented.example/originals/\(kind)/\(seconds)"
                let result = Census.Result(
                    repository: "stack-forks/owner-coder",
                    head: head,
                    kind: kind,
                    state: state,
                    detail: "invented",
                    unpassed: unpassed,
                    run: run,
                    at: at(seconds)
                )
                _ = try await store.record(Census.Sweep(kind: kind, run: run, at: at(seconds), results: [result], lint: [], gates: []))
            }
            func missing(_ seconds: Int64) async throws(ISO.`9075`.`3`.Error) -> [String] {
                try await store.originals().filter { $0.repository == fork }.flatMap { $0.missing(at: at(seconds)) }.map(\.rawValue)
            }
            try await state("stack-forks/unmeasured", .init(class: .fork))
            try await state("stack/standard", .init(class: .standard, baselines: [.init(commit: baseline)]))
            try await state(fork.underlying, .init(class: .fork, baselines: [.init(commit: baseline)]))
            expect("only a fork with a baseline has an original, under the name GitHub spells", try await store.originals().map(\.repository), [fork])
            expect("an original nothing was measured of lacks Linux and macOS", try await missing(100), ["linux", "macos"])

            let named: [Sweep::Sweep.Unpassed] = [
                .init(test: "Coder_Tests.Box/testInvalid", outcome: .failed, reason: "\"a\" is not 'b'"), .init(test: "Coder_Tests.Box/testPhoto", outcome: .skipped),
            ]
            try await record(.linux, baseline, .red, nil, at: 900)
            try await record(.macos, baseline, .green, nil, at: 900)
            expect("a result from before tests were named is measured again at once", try await missing(901), ["linux", "macos"])
            try await record(.linux, baseline, .red, named, at: 1_000)
            try await record(.macos, baseline, .notrun, nil, at: 1_000)
            expect("a red result with its names is kept as the answer", try await missing(1_000 + Census.Original.retry), ["macos"])
            expect("a run that did not measure is not repeated within a day", try await missing(2_000), [])
            try await record(.macos, baseline, .red, [], at: 3_000)
            expect("an original that does not build has a result, and is measured once", try await missing(1_000_000), [])

            let mine: [Sweep::Sweep.Unpassed] = [.init(test: "Coder_Tests.Box/testMine", outcome: .failed)]
            try await record(.linux, head, .red, mine, at: 4_000)
            let builds = try await store.comparison(repository: fork)?.builds ?? []
            let linux = builds.first { $0.platform == .linux }
            let macos = builds.first { $0.platform == .macos }
            expect("the comparison lists what did not pass in the original, by platform", linux?.before?.unpassed, named)
            expect("a platform's list holds no test of another platform", macos?.before?.unpassed, [])
            expect("what fails in the fork stands on its own side", linux?.after?.unpassed, mine)
            func shown(_ kind: Census.Check.Kind, _ state: Census.Check.State? = nil) async throws(ISO.`9075`.`3`.Error) -> [Census.Check.State] {
                try await store.checks(repository: "stack-forks/owner-coder", kind: kind, state: state).map(\.state)
            }
            expect("a test that fails in the fork alone leaves the fork red", try await shown(.linux), [.red])
            try await record(.linuxDefault, head, .red, [.init(test: "Box/testInvalid", outcome: .failed)], at: 5_000)
            expect("a test that fails in the original too is no red of the fork", try await shown(.linuxDefault), [.green])
            expect("the fork is found green when green is asked", try await shown(.linuxDefault, .green), [.green])
            expect("and not found when red is asked", try await shown(.linuxDefault, .red), [])
            try await state(fork.underlying, .init(class: .fork, platforms: ["apple"], baselines: [.init(commit: head)]))
            expect("a baseline stated anew is measured, on the platforms stated", try await missing(1_000_000), ["macos"])
            return violations
        }
    }
#endif
