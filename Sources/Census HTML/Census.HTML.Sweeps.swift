#if HTML
    import Cardinal
    public import Census
    public import Census_Words
    import Census_Routing
    public import HTML
    import Tagged
    import Time

    extension Census.HTML {
        public struct Sweeps: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let table: Table
            let jobs: Table
            let totals: Table

            public init(_ sweeps: Census.Sweeps, words: Census.Words = .english) {
                self.words = words
                summary =
                    Swift.String(sweeps.sweeps.count) + " sweeps, the newest first. The database holds "
                    + (sweeps.database.map { Swift.String(Swift.Int(clamping: $0)) + " bytes." } ?? "an unknown number of bytes.")
                    + (sweeps.bound.map { " Census writes nothing from " + Swift.String(Swift.Int(clamping: $0)) + " bytes on." } ?? "")
                func seconds(_ value: Swift.Int64?) -> Swift.String { value.map { Swift.String($0) } ?? "" }
                table = Table(
                    heads: [
                        words.sweep, words.kindLabel, words.finished, words.partial, words.results, words.green, words.red, words.runnerSeconds,
                        words.waitSeconds, words.swift, words.image, words.rule, words.run,
                    ],
                    rows: sweeps.sweeps.map { sweep in
                        Row(
                            cells: [
                                Swift.String(sweep.id.underlying), sweep.kind.description, Census.HTML.moment(sweep.at),
                                sweep.partial ? "partial" : "whole", Swift.String(Swift.Int(clamping: sweep.results)),
                                Swift.String(Swift.Int(clamping: sweep.green)), Swift.String(Swift.Int(clamping: sweep.red)),
                                seconds(sweep.ran), seconds(sweep.waited), sweep.swift, sweep.image, sweep.rule, sweep.run,
                            ],
                            link: (0, Census.Pages.Page.sweeps(nil, sweep.id, nil).address)
                        )
                    }
                )
                let one = sweeps.sweeps.count == 1 ? sweeps.sweeps[0] : nil
                func number(_ value: Cardinal?) -> Swift.String { value.map { Swift.String(Swift.Int(clamping: $0)) } ?? "" }
                jobs = Table(
                    heads: [
                        words.job, words.part, words.tested, words.members, words.buildSeconds, words.testSeconds, words.rounds, words.seconds, words.waitSeconds, words.runnerSeconds,
                        words.conclusion,
                    ],
                    rows: (one?.jobs ?? []).map { job in
                        Row(
                            cells: [
                                job.name, job.part ?? "", number(job.tested), number(job.members), number(job.build),
                                number(job.test), number(job.rounds), number(job.seconds), seconds(job.waited),
                                seconds(job.ran), job.conclusion,
                            ],
                            link: nil
                        )
                    }
                )
                totals = Table(
                    heads: [words.rule, words.tool, words.severity, words.findings, words.repositories],
                    rows: (one?.totals ?? []).map { total in
                        Row(
                            cells: [
                                total.rule, total.tool.description, total.severity.description,
                                Swift.String(Swift.Int(clamping: total.findings)), Swift.String(Swift.Int(clamping: total.repositories)),
                            ],
                            link: (0, Census.Pages.Page.rules(nil, total.tool, total.rule).address)
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Sweeps: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            table
            HTML.h2 { words.jobs }
            jobs
            HTML.h2 { words.lintTotals }
            totals
        }
    }
#endif
