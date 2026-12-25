#if Store && Rules
    import Cardinal
    import Census
    import Git

    extension Census.Laws {
        struct Signalled: Sendable {
            let law: Swift.String
            let results: [Result]
            let signals: [Swift.String]
        }
    }

    extension Census.Laws.Signalled {
        static func usual(_ seconds: Cardinal, days: Swift.Range<Int64>) -> [Result] {
            days.map { .init(state: .green, day: $0, seconds: seconds) }
        }

        static func budget(_ seconds: Swift.Int) -> Swift.String {
            "test budget: its tests took \(seconds) s, over the budget of 10 s"
        }

        static func slowdown(_ seconds: Swift.Int, from median: Swift.Int) -> Swift.String {
            "slowdown: its tests took \(seconds) s, where they took \(median) s in the seven days before"
        }

        static var all: [Self] {
            [
                .init(
                    law: "a red latest result is red",
                    results: [.init(state: .green, day: 0), .init(state: .red, day: 1, head: 502, detail: "error: x")],
                    signals: ["red: error: x"]
                ),
                .init(
                    law: "a latest result not built is red",
                    results: [.init(state: .notbuilt, day: 1, detail: "it depends on invented/beta: x")],
                    signals: ["red: it depends on invented/beta: x"]
                ),
                .init(
                    law: "a red latest result that timed out is a timeout",
                    results: [.init(state: .red, day: 0, reason: .timeout, detail: "its tests did not end")],
                    signals: ["timeout: its tests did not end"]
                ),
                .init(law: "ten seconds are within the budget", results: usual(10, days: 0..<1), signals: []),
                .init(law: "eleven seconds are over the budget", results: usual(11, days: 0..<1), signals: [budget(11)]),
                .init(
                    law: "twice the usual time and thirty seconds more is a slowdown",
                    results: usual(40, days: 0..<5) + usual(80, days: 5..<6),
                    signals: [budget(80), slowdown(80, from: 40)]
                ),
                .init(law: "less than twice is none", results: usual(40, days: 0..<5) + usual(69, days: 5..<6), signals: [budget(69)]),
                .init(law: "less than thirty seconds more is none", results: usual(2, days: 0..<5) + usual(8, days: 5..<6), signals: []),
                .init(law: "older than seven days is not usual", results: usual(2, days: 0..<3) + usual(40, days: 11..<12), signals: [budget(40)]),
                .init(
                    law: "seven days before is usual",
                    results: usual(2, days: 0..<1) + usual(40, days: 7..<8),
                    signals: [budget(40), slowdown(40, from: 2)]
                ),
                .init(
                    law: "the usual time of an even count is the upper of the two middle ones: less than twice it",
                    results: usual(20, days: 0..<1) + usual(50, days: 1..<2) + usual(90, days: 2..<3),
                    signals: [budget(90)]
                ),
                .init(
                    law: "the usual time of an even count is the upper of the two middle ones: twice it",
                    results: usual(20, days: 0..<1) + usual(50, days: 1..<2) + usual(100, days: 2..<3),
                    signals: [budget(100), slowdown(100, from: 50)]
                ),
                .init(
                    law: "heads both green and red from a failing test fail now and then, named in order",
                    results: [
                        .init(state: .red, day: 0, head: 504, reason: .test, detail: "a test failed"),
                        .init(state: .red, day: 1, head: 503, reason: .timeout, detail: "did not end"),
                        .init(state: .green, day: 2, head: 504),
                        .init(state: .green, day: 3, head: 503),
                    ],
                    signals: [
                        "now and then: head \([503, 504 as UInt].map { Swift.String(Git.Object.ID.invented($0).description.prefix(7)) }.sorted().joined(separator: ", "))"
                            + " was both green and red: a test fails now and then"
                    ]
                ),
                .init(
                    law: "a head that did not compile and then did is steady",
                    results: [.init(state: .red, day: 0, reason: .compile, detail: "error: x"), .init(state: .green, day: 1)],
                    signals: []
                ),
                .init(law: "a result not run says nothing where no result ran before", results: [.init(state: .notrun, day: 0)], signals: []),
                .init(
                    law: "a result not run after a green one says that the check could not run",
                    results: [.init(state: .green, day: 0), .init(state: .notrun, day: 1, detail: "the tool failed")],
                    signals: ["could not run: the tool failed"]
                ),
                .init(
                    law: "a result not run at the head of a green one says it too",
                    results: [.init(state: .green, day: 0, head: 507), .init(state: .notrun, day: 1, head: 507, detail: "the tool failed")],
                    signals: ["could not run: the tool failed"]
                ),
                .init(
                    law: "a check that runs again is no longer one that could not run",
                    results: [.init(state: .green, day: 0), .init(state: .notrun, day: 1, detail: "x"), .init(state: .green, day: 2)],
                    signals: []
                ),
                .init(
                    law: "a result not run does not hide the red one before it",
                    results: [.init(state: .red, day: 0, detail: "error: y"), .init(state: .notrun, day: 1)],
                    signals: ["red: error: y", "could not run: "]
                ),
            ]
        }
    }
#endif
