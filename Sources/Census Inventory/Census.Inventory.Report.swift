#if Inventory
    import Cardinal
    public import Census
    import Git
    import GitHub_API
    import IETF_RFC_3339
    import JSON
    import Sweep
    import Tagged
    public import Time

    extension Census.Inventory {
        struct Report {
            let repository: Census.Repository.ID
            let head: Git.Object.ID
            let platform: Swift.String
            let run: Swift.String
            let at: Time.Instant
            let lines: [JSON]
            let package: JSON

            init(parsing bytes: [Swift.UInt8], closedBy key: Swift.String = "package") throws(Census.Inventory.Error) {
                let record: JSON
                do throws(JSON.Error) {
                    record = try JSON.parse(Swift.String(decoding: bytes, as: Swift.UTF8.self))
                } catch {
                    throw .report("\(error)")
                }
                guard record.isObject else { throw .report("not an object") }
                let repository = Swift.String(record["repository"])
                guard repository.split(separator: "/").count == 2 else { throw .report("no repository as owner/name") }
                guard let head = Git.Object.ID(rawValue: Swift.String(record["sha"])) else { throw .report("no sha") }
                let run = Swift.String(record["run"])
                guard !run.isEmpty else { throw .report("no run") }
                do throws(IETF.RFC.`3339`.DateTime.Error) {
                    at = Time.Instant(try IETF.RFC.`3339`.DateTime(Swift.String(record["started"])))
                } catch {
                    throw .report("started is no RFC 3339 time: \(error)")
                }
                let all = record["lines"].array ?? []
                guard let package = all.last(where: { !$0[key].isNull }) else { throw .report("no line for the package") }
                self.repository = .init(repository)
                self.head = head
                self.platform = Swift.String(record["platform"])
                self.run = run
                self.lines = all.filter { $0[key].isNull }
                self.package = package
            }
        }
    }

    extension Census.Inventory.Report {
        static func state(of report: Self) throws(Census.Inventory.Error) -> Census.Check.State {
            guard let state = Census.Check.State(rawValue: Swift.String(report.package["state"])), state.isVerdict else {
                throw .report("the package's state is not green, red, excepted, empty or offplatform")
            }
            return state
        }

        static func number(_ json: JSON) -> Swift.Int { Swift.Int(json) ?? 0 }

        static func path(_ json: JSON) -> Git.Path? {
            Git.Path(rawValue: Swift.String(json))
        }
    }

    extension Census.Coverage {
        public init(parsing bytes: [Swift.UInt8]) throws(Census.Inventory.Error) {
            let report = try Census.Inventory.Report(parsing: bytes)
            let state = try Census.Inventory.Report.state(of: report)
            var generated: Cardinal = 0
            let functions = report.lines.compactMap { line -> Census.Coverage.Function? in
                let target = Swift.String(line["target"])
                guard !target.isEmpty, let state = Census.Coverage.Function.State(rawValue: Swift.String(line["state"])) else { return nil }
                if state == .absent {
                    return .init(target: target, name: Swift.String(line["declaration"]), state: .absent)
                }
                let file = Census.Inventory.Report.path(line["file"])
                if file?.components.contains("Generated") ?? false {
                    generated += 1
                    return nil
                }
                return .init(
                    target: target,
                    name: Swift.String(line["function"]),
                    file: file,
                    line: .init(Census.Inventory.Report.number(line["line"])),
                    count: Cardinal(UInt(max(0, Census.Inventory.Report.number(line["count"])))),
                    state: state
                )
            }
            self.init(
                repository: report.repository,
                head: report.head,
                platform: report.platform,
                run: report.run,
                at: report.at,
                state: state,
                lines: .init(
                    total: Cardinal(UInt(max(0, Census.Inventory.Report.number(report.package["lines"])))),
                    executed: Cardinal(UInt(max(0, Census.Inventory.Report.number(report.package["lines executed"]))))
                ),
                passed: Swift.Bool(report.package["tests passed"]) ?? false,
                functions: functions,
                generated: generated
            )
        }
    }

    extension Census.Conformances {
        public init(parsing bytes: [Swift.UInt8]) throws(Census.Inventory.Error) {
            let report = try Census.Inventory.Report(parsing: bytes)
            let state = try Census.Inventory.Report.state(of: report)
            let answers = report.lines.compactMap { line -> Census.Conformances.Answer? in
                let target = Swift.String(line["target"])
                let type = Swift.String(line["type"])
                guard !target.isEmpty, !type.isEmpty else { return nil }
                return .init(
                    target: target,
                    type: type,
                    conformance: line["conformance"].isNull ? "" : Swift.String(line["conformance"]),
                    state: Swift.String(line["state"]),
                    frozen: Swift.Bool(line["frozen"]) ?? false,
                    generic: Swift.Bool(line["generic"]) ?? false,
                    finding: line["finding"].isNull ? "" : Swift.String(line["finding"]),
                    message: line["message"].isNull ? "" : Swift.String(line["message"])
                )
            }
            self.init(
                repository: report.repository,
                head: report.head,
                platform: report.platform,
                run: report.run,
                at: report.at,
                state: state,
                types: Cardinal(UInt(max(0, Census.Inventory.Report.number(report.package["types"])))),
                answers: answers
            )
        }
    }

    extension Census.Testing {
        public init(parsing bytes: [Swift.UInt8]) throws(Census.Inventory.Error) {
            let report = try Census.Inventory.Report(parsing: bytes, closedBy: "obligations")
            var found: [Rule: Cardinal] = [:]
            for line in report.lines where !line["rule"].isNull {
                guard let rule = Rule(rawValue: Swift.String(line["rule"])) else { throw .report("no rule \(Swift.String(line["rule"]))") }
                found[rule, default: 0] += 1
            }
            self.init(
                repository: report.repository,
                head: report.head,
                platform: report.platform,
                run: report.run,
                at: report.at,
                counts: Rule.allCases.map { .init(rule: $0, findings: found[$0] ?? 0) },
                bodies: report.lines.compactMap { line in
                    guard !line["body"].isNull, let file = Census.Inventory.Report.path(line["file"]) else { return nil }
                    return .init(
                        name: Swift.String(line["name"]),
                        file: file,
                        line: Cardinal(UInt(max(0, Census.Inventory.Report.number(line["line"])))),
                        digest: .init(Swift.String(line["body"]))
                    )
                }
            )
        }
    }

    extension Census.Growth {
        public init(parsing bytes: [Swift.UInt8]) throws(Census.Inventory.Error) {
            let report = try Census.Inventory.Report(parsing: bytes)
            guard let judged = Swift.Bool(report.package["judged"]), let allowance = Swift.Int(report.package["allowance"]), allowance >= 0 else {
                throw .report("the package's line does not say whether it is judged and what a target may grow")
            }
            var targets: [Target] = []
            var commits: [Commit] = []
            for line in report.lines {
                if !line["target"].isNull {
                    let name = Swift.String(line["target"])
                    guard let lines = Swift.Int(line["lines"]), lines >= 0 else { throw .report("no lines of the target \(name)") }
                    targets.append(.init(name: name, lines: Cardinal(UInt(lines))))
                } else if !line["commit"].isNull {
                    commits.append(try Commit(line))
                }
            }
            self.init(
                repository: report.repository,
                head: report.head,
                run: report.run,
                at: report.at,
                isJudged: judged,
                allowance: Cardinal(UInt(allowance)),
                targets: targets,
                commits: commits
            )
        }
    }

    extension Census.Replay {
        public init(parsing bytes: [Swift.UInt8], at: Time.Instant) throws(Census.Inventory.Error) {
            let record: JSON
            do throws(JSON.Error) {
                record = try JSON.parse(Swift.String(decoding: bytes, as: Swift.UTF8.self))
            } catch {
                throw .report("\(error)")
            }
            let repository = Swift.String(record["repository"])
            guard repository.split(separator: "/").count == 2 else { throw .report("no repository as owner/name") }
            guard let head = Git.Object.ID(rawValue: Swift.String(record["sha"])) else { throw .report("no sha") }
            let run = Swift.String(record["run"])
            guard !run.isEmpty else { throw .report("no run") }
            guard let readings = record["resident"].array, let running = Census.Sweep.cardinal(record["running"]) else {
                throw .report("no resident readings, or no count of the statements still running")
            }
            var resident: [Cardinal] = []
            for reading in readings {
                guard let bytes = Census.Sweep.cardinal(reading) else { throw .report("a resident reading is no count of bytes") }
                resident.append(bytes)
            }
            self.init(repository: .init(repository), head: head, run: run, at: at, resident: resident, running: running)
        }
    }

    extension Census.Speed {
        public init(parsing bytes: [Swift.UInt8]) throws(Census.Inventory.Error) {
            let record: JSON
            do throws(JSON.Error) {
                record = try JSON.parse(Swift.String(decoding: bytes, as: Swift.UTF8.self))
            } catch {
                throw .report("\(error)")
            }
            let repository = Swift.String(record["repository"])
            guard repository.split(separator: "/").count == 2 else { throw .report("no repository as owner/name") }
            guard let head = Git.Object.ID(rawValue: Swift.String(record["sha"])) else { throw .report("no sha") }
            guard let baseline = Git.Object.ID(rawValue: Swift.String(record["baseline"])) else { throw .report("no baseline") }
            guard let platform = Census.Check.Kind(rawValue: Swift.String(record["platform"])) else { throw .report("no platform") }
            guard let load = Census.Measure.Load(rawValue: Swift.String(record["load"])) else { throw .report("no load") }
            let run = Swift.String(record["run"])
            guard !run.isEmpty else { throw .report("no run") }
            let at: Time.Instant
            do throws(IETF.RFC.`3339`.DateTime.Error) {
                at = Time.Instant(try IETF.RFC.`3339`.DateTime(Swift.String(record["started"])))
            } catch {
                throw .report("started is no RFC 3339 time: \(error)")
            }
            var amounts: [Amount] = []
            var seen: Swift.Set<Amount.Key> = []
            for line in record["measures"].array ?? [] {
                let suite = Swift.String(line["suite"])
                guard !suite.isEmpty, let metric = Census.Measure.Metric(rawValue: Swift.String(line["metric"])), Census.Measure.Metric.timed.contains(metric),
                    let before = Census.Sweep.cardinal(line["before"]), let after = Census.Sweep.cardinal(line["after"])
                else { throw .report("a measure without a suite, a metric, before or after") }
                guard seen.insert(.init(suite: suite, metric: metric)).inserted else { throw .report("two measures of the \(metric) of \(suite)") }
                amounts.append(.init(suite: suite, metric: metric, before: before, after: after))
            }
            guard !amounts.isEmpty else { throw .report("no measure") }
            self.init(repository: .init(repository), head: head, baseline: baseline, platform: platform, load: load, run: run, at: at, amounts: amounts)
        }
    }

    extension Census.Requests {
        public init(parsing bytes: [Swift.UInt8]) throws(Census.Inventory.Error) {
            let report = try Census.Inventory.Report(parsing: bytes, closedBy: "requests at once")
            guard
                let memory = Census.Sweep.cardinal(report.package["memory"]),
                let requests = Census.Sweep.cardinal(report.package["requests at once"]),
                let budget = Self.budget(memory: memory, atOnce: requests)
            else { throw .report("the last line does not say the memory the instance leaves free and how many requests run at once") }
            var measured: [Census.Allocation.Growth] = []
            var unmade: [Census.Allocation.Uncounted] = []
            for line in report.lines {
                let said: Sweep::Sweep.Allocations.Line
                do throws(JSON.Error) { said = try .init(json: line) } catch { throw .report("a line of a request: \(error)") }
                switch said {
                case .growth(let line):
                    measured.append(.init(line, repository: report.repository, head: report.head, budget: budget, run: report.run, at: report.at))

                case .unmeasured(let line):
                    unmade.append(.init(line, repository: report.repository, head: report.head, run: report.run, at: report.at))

                case .count, .uncounted: continue
                }
            }
            guard !measured.isEmpty || !unmade.isEmpty else { throw .report("no line of a request") }
            self.init(repository: report.repository, head: report.head, run: report.run, at: report.at, budget: budget, measured: measured, unmade: unmade)
        }
    }

    extension Census.Allocation.Growth {
        init(
            _ line: Sweep::Sweep.Allocations.Growth,
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            budget: Cardinal? = nil,
            run: Swift.String,
            at: Time.Instant
        ) {
            self.init(
                repository: repository,
                head: head,
                target: line.target,
                call: line.call,
                size: line.size,
                small: .init(calls: line.small, bytes: line.light),
                large: .init(calls: line.large, bytes: line.heavy),
                budget: budget,
                run: run,
                at: at
            )
        }
    }

    extension Census.Allocation.Uncounted {
        init(_ line: Sweep::Sweep.Allocations.Unmeasured, repository: Census.Repository.ID, head: Git.Object.ID, run: Swift.String, at: Time.Instant) {
            self.init(repository: repository, head: head, target: line.target, declaration: line.call, reason: line.reason, run: run, at: at)
        }
    }

    extension Census.Growth.Commit {
        init(_ line: JSON) throws(Census.Inventory.Error) {
            func commit(_ json: JSON) throws(Census.Inventory.Error) -> Git.Object.ID {
                guard let id = Git.Object.ID(rawValue: Swift.String(json)) else { throw .report("\(Swift.String(json)) is no commit") }
                return id
            }
            var parents: [Git.Object.ID] = []
            for parent in line["parents"].array ?? [] { parents.append(try commit(parent)) }
            self.init(
                id: try commit(line["commit"]),
                parents: parents,
                targets: Swift.Set((line["targets"].array ?? []).map { Swift.String($0) }),
                issues: (line["issues"].array ?? []).compactMap { named in
                    guard let issue = Census.Exception.Issue(Swift.String(named["issue"])) else { return nil }
                    return .init(issue, state: GitHub.API.Issue.State(rawValue: Swift.String(named["state"])))
                }
            )
        }
    }

    extension Census.Unused {
        public init(parsing bytes: [Swift.UInt8]) throws(Census.Inventory.Error) {
            let report = try Census.Inventory.Report(parsing: bytes)
            let symbols = report.lines.compactMap { line -> Census.Unused.Symbol? in
                let module = Swift.String(line["module"])
                let name = Swift.String(line["symbol"])
                guard !module.isEmpty, !name.isEmpty else { return nil }
                return .init(
                    module: module,
                    name: name,
                    kind: Swift.String(line["kind"]),
                    word: Swift.String(line["word"]),
                    dependents: (line["dependents"].array ?? []).map { Swift.String($0) }
                )
            }
            self.init(
                repository: report.repository,
                head: report.head,
                platform: report.platform,
                run: report.run,
                at: report.at,
                dependents: (report.package["dependents"].array ?? []).map { Swift.String($0) },
                symbols: symbols
            )
        }
    }
#endif
