#if Inventory
    import Cardinal
    import Census
    import Git
    import GitHub_API
    import IETF_RFC_3339
    import JSON
    import Sweep

    extension Sweep::Sweep.Record {
        init(_ work: Census.Sweep.Work) {
            let jobs = work.jobs.map(Sweep::Sweep.Job.init)
            let outcomes = work.outcomes
            let heads = work.heads.map { ("\(Swift.String($0["owner"]))/\(Swift.String($0["name"]))", Swift.String($0["sha"])) }
            self.init(
                header: .init(
                    platform: work.platform,
                    run: work.run,
                    started: work.started,
                    finished: work.finished,
                    partial: work.partial,
                    scope: work.scope,
                    tested: work.tested,
                    rule: work.rule,
                    swift: work.toolchains.first { !$0.swift.isEmpty }?.swift ?? "",
                    image: work.toolchains.first { !$0.image.isEmpty }?.image ?? "",
                    jobs: jobs,
                    counts: outcomes.reduce(into: [:]) { counts, outcome in counts[outcome.state.rawValue, default: 0] += 1 },
                    heads: .init(heads) { _, last in last },
                    parts: (work.plan["parts"].array ?? []).map { part in
                        let id = Swift.String(part["id"])
                        return .init(part, timing: work.timings.first { $0.part == id }, job: jobs.first { $0.part == id })
                    }
                ),
                results: outcomes,
                lint: work.lint.sorted { $0.name < $1.name },
                allocations: work.allocations.sorted { $0.check.name < $1.check.name },
                validate: work.validate.sorted { $0.name < $1.name },
                hops: work.hops.sorted { $0.check.name < $1.check.name },
                hidden: work.hidden.sorted { $0.check.name < $1.check.name },
                readme: work.readme.sorted { $0.check.name < $1.check.name },
                interface: work.interface.sorted { $0.name < $1.name },
                coverage: work.coverage.sorted { $0.name < $1.name },
                conformances: work.conformances.sorted { $0.name < $1.name },
                laws: work.laws.sorted { $0.name < $1.name },
                settings: work.settings.sorted { $0.check.name < $1.check.name },
                measures: work.measures.sorted { $0.name < $1.name },
                expectations: work.expectations.sorted { ($0.name, $0.commit.description, $0.file, $0.line) < ($1.name, $1.commit.description, $1.file, $1.line) }
            )
        }
    }

    extension Sweep::Sweep.Part {
        init(_ part: JSON, timing: Sweep::Sweep.Timing?, job: Sweep::Sweep.Job?) {
            func count(_ json: JSON) -> Cardinal { Cardinal(UInt(json.array?.count ?? 0)) }
            self.init(
                id: Swift.String(part["id"]),
                tested: count(part["tested"]),
                members: count(part["members"]),
                files: Census.Sweep.cardinal(part["files"]) ?? 0,
                build: timing?.build,
                rounds: timing?.rounds,
                test: timing?.test,
                seconds: timing?.seconds,
                queued: job?.queued,
                started: job?.started,
                completed: job?.completed,
                conclusion: job?.conclusion
            )
        }
    }

    extension Sweep::Sweep.Job {
        init(_ job: GitHub.API.Workflow.Run.Job) {
            self.init(
                name: job.name,
                queued: job.queued?.description,
                started: job.started?.description,
                completed: job.completed?.description,
                conclusion: job.conclusion.map(Self.word(of:)),
                runner: job.runner,
                part: Self.part(of: job.name)
            )
        }

        static func word(of conclusion: GitHub.API.Workflow.Run.Job.Conclusion) -> Swift.String {
            switch conclusion {
            case .success: "success"
            case .failure: "failure"
            case .cancelled: "cancelled"
            case .skipped: "skipped"
            case .neutral: "neutral"
            case .timedOut: "timed_out"
            case .actionRequired: "action_required"
            }
        }

        static func part(of name: Swift.String) -> Swift.String? {
            guard name.hasSuffix(")"), let open = name.lastIndex(of: "(") else { return nil }
            let part = name[name.index(after: open)..<name.index(before: name.endIndex)]
            guard !part.isEmpty, !part.contains(","), !part.contains("("), !part.contains(")") else { return nil }
            return Swift.String(part)
        }
    }
#endif
