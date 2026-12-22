#if MCP
    public import Census
    import Census_Inventory
    import GitHub
    import Interface
    import JSON
    public import Model_Context_Protocol_Server
    import Model_Context_Protocol_Interface
    import Operation
    import Tagged

    extension Census {
        public enum MCP {}
    }

    extension Census.MCP {
        public static func server(_ pages: Census.Pages, version: Swift.String) -> ModelContextProtocol.Server {
            ModelContextProtocol.Server(
                name: "census",
                version: version,
                instructions: """
                    census holds facts about a fleet of Swift packages and asks the fleet rules of them. \
                    census_worklist is what there is to do, package by package, and for one repository also its latest \
                    checks and lint counts, the height of each of its packages, and how many findings of each counted rule (general body, unlinked \
                    parts, body copy, repeated, shared and lower passage, shared number) it had in the last runs; a finding shows the verdict stated on it, and one an \
                    exception with an open issue holds stands apart under exceptions; census_findings what each rule finds; census_runs the runs stored. Every \
                    answer of these is the latest run unless a run number is given. Every answer of a reading tool also says how \
                    old it is, in a second text block and, where the answer is an object, as its member as-of: the run \
                    it comes from with its time, and, for one repository, the commit and time of its interface, its \
                    lint counts and its checks; an answer older than the head you work on does not hold that head. \
                    census_declarations gives with each match the commit and time of the interface it was found in. \
                    census_checks is the latest check \
                    of each repository on each kind of build (green, red, excepted, empty: nothing to judge, or \
                    offplatform: the package is not for that platform), with a lint check for each repository once at zero lint \
                    findings at a head: red with its findings named when a tool finds anything at its head, else green; \
                    and census_lint the latest \
                    count of each lint tool's findings in each repository, both as the sweeps recorded them; a tool \
                    that could not measure a repository is unmeasured and has no count. census_rules is the lint by \
                    rule: the fleet's totals, a repository's counts, or the repositories that hold one rule. census_mentions lists the files of the fleet that write a name of a module, to ask before a public name \
                    is renamed or removed. census_sites \
                    gives the file, line and message of each open warning and error of a repository, as the newest \
                    linux sweep found them. \
                    census_sweeps is the sweeps kept, newest first, with their toolchain, runner time and the size \
                    of the database; with a sweep number, its jobs and parts with their times and the lint totals \
                    after it. census_harness is the latest result of the harness (fix, rename, retire) in each \
                    repository: whether the tool's change was kept, why, and the findings before and after; a kept \
                    change is in the repository only once it was applied there. census_loosenings is the test \
                    expectations that commits removed or loosened, as the sweeps found them, newest first: each with \
                    its repository, commit, file, line, kind and whether the commit's message names the test. census_traits is what each manifest of one repository asks of \
                    each dependency and what it has to: the traits behind each product it takes, and the traits it \
                    names without need. census_burden is what each library makes its users resolve and not build: per \
                    dependency the products and traits behind which it is taken, and per user the packages it resolves \
                    only for that, and those a trait keeps away. census_counts is the latest allocation count of each repository: each \
                    public call with its count, what it expects and whether it held, and each declaration not counted \
                    with its reason; with them the hop count and the hidden-dependency count of each repository: how \
                    many functions of its default-trait release build read state no parameter gives them (a task \
                    local, global storage, the clock, randomness, the environment, files, the network, other \
                    processes), and for one repository each function where such a dependency comes in, with its lines. \
                    census_ready says whether each repository is ready for its tag at the head the \
                    census read last, and names what is missing: lint findings, red once the repository was at zero, a check that does not pass, validate not green, a \
                    package cycle it is on, and each finding of unlinked parts or body copy that has no verdict in a repository \
                    that rule once found at zero; it lists the \
                    repository's exceptions with their issues. A check passes when it is green, empty or offplatform, \
                    or excepted while an exception whose issue is open excepts it; an excepted check with no such \
                    exception is missing as an exception without an open issue. census_results is every result kept \
                    of one repository: those of the newest 10 sweeps of each kind and its latest of each kind, with \
                    its reason, tests and test seconds; census_days its \
                    daily summaries over 90 days. census_catalogue is the fleet's libraries, by class, each with its \
                    class, its depth, its products, what it takes and what takes it; census_entry is one of them; \
                    census_status is what the latest checks found, kind by kind, and every exception with its issue. census_placement is census's \
                    inventory of each public repository: where it is held, its class, its stated README family, its \
                    platforms, Embedded target, a fork's upstream and the version it matches, how its CI runs, and its depth. \
                    census_thinning surfaces top-layer thinning opportunities: top-heavy downstream repositories (leaves, \
                    hosts, instances) and low-level modules imported repeatedly across downstream repositories. \
                    census_namesakes lists each public nested type whose last name has the concept of an atom that its \
                    package does not take: a question whether the atom can be used, never a verdict. census_settled \
                    lists each public type of a library that is not frozen and kept its layout over several heads: a \
                    question whether to freeze it. census_locks lists every stored lock of the fleet, in sources and \
                    in tests, with its type and the reason written at its declaration: a list, never a verdict. census_roles \
                    answers which package plays a role: each library with what it is for, and every other repository \
                    that declares its top-level name. census_symbols gives the public interface of one repository at the \
                    head it was last read: every public declaration with its signature and its conformances, from the \
                    symbol graph. census_declarations answers, for one or more words, which public declarations of the \
                    fleet hold them in their name or signature, the lowest package first: ask it before you write a function. \
                    census_comparison sets a thin fork at its baseline, before gutting, beside its current head; \
                    census_coverage gives which functions of one repository's libraries its tests ran, \
                    and census_conformances which of Sendable, Equatable and Hashable its public value types have, \
                    could have, or state without need; each stands beside the check of its kind. census_unused lists \
                    the public names of one repository that no other repository of the fleet uses: a report that gates \
                    nothing.
                    """,
                tools: tools(pages)
            )
        }

        public static func tools(_ pages: Census.Pages) -> [ModelContextProtocol.Server.Tool] {
            ModelContextProtocol.Server.Tool.tools(of: pages, descriptions: descriptions).map { following(renames: dating($0, in: pages), in: pages) }
        }

        public static func tools(_ pages: Census.Pages, writing: Census.Writing) -> [ModelContextProtocol.Server.Tool] {
            tools(pages) + [state(writing.state), judge(writing.judge)]
        }

        public static func placement(_ pages: Census.Pages) -> ModelContextProtocol.Server.Tool {
            following(renames: dating(ModelContextProtocol.Server.Tool(Census.Pages.Placement.self, of: pages, at: .root, descriptions: descriptions), in: pages), in: pages)
        }

        static func dating(_ tool: ModelContextProtocol.Server.Tool, in pages: Census.Pages) -> ModelContextProtocol.Server.Tool {
            var tool = tool
            let call = tool.call
            tool.call = { given in
                var result = await call(given)
                let question = Census.Age.Question(
                    run: Swift.Int(given["run"]).map { Census.Run.ID($0) },
                    repository: (text(given["repository"]) ?? text(given["atom"])).map { Census.Repository.ID($0) }
                )
                guard !result.isError, let age = await pages.age(question) else { return result }
                let stated: (Swift.String, JSON) = ("as-of", age.json)
                if result.structuredContent != nil, case .text(let body)? = result.content.first {
                    do {
                        if let members = try JSON.parse(body).object {
                            let value = JSON.object(members.map { ($0.key, $0.value) } + [stated])
                            result.structuredContent = ModelContextProtocol.Tool.Call.Result(value: value).structuredContent
                        }
                    } catch {
                        return result
                    }
                }
                result.content.append(.text(JSON.object([stated]).serialize()))
                return result
            }
            return tool
        }

        static func following(renames tool: ModelContextProtocol.Server.Tool, in pages: Census.Pages) -> ModelContextProtocol.Server.Tool {
            var tool = tool
            let call = tool.call
            tool.call = { given in
                guard let asked = text(given["repository"]), let held = try? await pages.placement(owner: nil, repository: nil) else {
                    return await call(given)
                }
                let known = Swift.Set(held.map { $0.repository.description.lowercased() })
                guard !known.contains(asked.lowercased()), let found = Census.Placement.renames(of: held)[asked.lowercased()], let members = given.object else {
                    return await call(given)
                }
                return await call(.object(members.map { $0.key == "repository" ? ($0.key, JSON.string(found.underlying)) : ($0.key, $0.value) }))
            }
            return tool
        }
    }

    extension Census.MCP {
        public static func state(_ state: @escaping Census.Writing.State) -> ModelContextProtocol.Server.Tool {
            let word: JSON = .object([("type", "string")])
            let row: JSON = .object([
                ("type", "object"),
                ("required", .array(["repository"])),
                (
                    "properties",
                    .object([
                        ("repository", .object([("type", "string"), ("description", "owner/name of the repository.")])),
                        ("class", .object([("type", "string"), ("enum", .array(Census.Repository.Class.allCases.map { .string($0.description) }))])),
                        (
                            "governs",
                            .object([
                                ("type", "boolean"),
                                (
                                    "description",
                                    "Whether it governs how the fleet works, as lint, census and the host do, whatever its class: a job that writes only such repositories is process work."
                                ),
                            ])
                        ),
                        ("readme", .object([("type", "string"), ("description", "The README's family, a letter such as E.")])),
                        (
                            "vendor",
                            .object([
                                ("type", "string"),
                                ("description", "The vendor whose API it is an unofficial interface for, such as Stripe; its README then says that it is unofficial and not affiliated."),
                            ])
                        ),
                        (
                            "clash",
                            .object([
                                ("type", "string"),
                                (
                                    "description",
                                    "Other software that declares the module of its first library product, such as Stripe's own iOS SDK; its README then says that the two cannot be linked into one app."
                                ),
                            ])
                        ),
                        ("platforms", .object([("type", "array"), ("items", word), ("description", "Such as apple, linux, windows, embedded; none is every platform.")])),
                        ("embedded-target", .object([("type", "string"), ("description", "The target the Embedded sweep builds.")])),
                        ("upstream", .object([("type", "string"), ("description", "A fork's upstream, as its URL.")])),
                        ("matches", .object([("type", "string"), ("description", "The upstream version a fork matches.")])),
                        (
                            "baseline",
                            .object([
                                ("type", "string"),
                                (
                                    "description",
                                    "The whole commit id of a thin fork before gutting: the untouched upstream commit. What a sweep or a reading measures at it is kept as the baseline, which census_comparison sets beside the fork's current head."
                                ),
                            ])
                        ),
                        ("ci", .object([("type", "string"), ("description", "per-issue for reproducers its own workflow runs one by one.")])),
                        ("role", .object([("type", "string"), ("description", "The role it holds in the fleet, in a few words, such as: contracts. census_roles answers by it.")])),
                        ("latest", .object([("type", "string"), ("description", "The newest version tag of a fork's upstream, such as 1.4.3; census latest states it.")])),
                        (
                            "organization",
                            .object([
                                ("type", "string"),
                                ("description", "The organization it belongs in, one of the fleet's organizations; its owner is where it is held now."),
                            ])
                        ),
                        (
                            "layer",
                            .object([
                                ("type", "string"),
                                ("enum", .array(Census.Repository.Layer.allCases.map { .string($0.description) })),
                                (
                                    "description",
                                    "The layer of a platform package, one that binds an operating system or its standard: standard (iso-9945), retry (posix), system (one system's own calls), joined (one system joined with the retry layer) or kernel (every system under one name). Null when it is no platform package. A package takes no platform package of a higher layer; the lint reads it."
                                ),
                            ])
                        ),
                        (
                            "upstream-tests",
                            .object([("type", "integer"), ("description", "How many tests of its upstream a fork's latest test run ran; stated with upstream-passing. census fork states it.")])
                        ),
                        ("upstream-passing", .object([("type", "integer"), ("description", "How many of them passed.")])),
                        ("differences", .object([("type", "array"), ("items", word), ("description", "The accepted differences a fork's README lists, one text each; census fork reads them.")])),
                        (
                            "exceptions",
                            .object([
                                ("type", "array"),
                                (
                                    "items",
                                    .object([
                                        ("type", "object"),
                                        ("required", .array(["kind", "issue", "who"])),
                                        (
                                            "properties",
                                            .object([
                                                ("kind", .object([("type", "string"), ("enum", .array(Census.Check.Kind.allCases.map { .string($0.description) }))])),
                                                ("issue", .object([("type", "string"), ("description", "The open issue whose work ends the exception, as owner/name#number.")])),
                                                ("who", .object([("type", "string"), ("description", "Who states the exception.")])),
                                            ])
                                        ),
                                    ])
                                ),
                                (
                                    "description",
                                    "The repository's exceptions, the whole list: each excepts it from one kind of check while its issue is open. An excepted check passes only with one. Empty when it has none."
                                ),
                            ])
                        ),
                        (
                            "tagged",
                            .object([
                                ("type", "array"), ("items", word),
                                (
                                    "description",
                                    "The tags of a fork whose commit, annotated tags peeled, is in its upstream's history, each as its name and its commit; empty when it holds none. census latest reads them."
                                ),
                            ])
                        ),
                        (
                            "names",
                            .object([
                                ("type", "array"), ("items", word),
                                (
                                    "description",
                                    "The words, besides owner/name, that name a private repository in a text, the whole list: an issue in a public repository may not hold one. Leave out a name that is an ordinary word. Shown to signed-in callers alone, and never for a public repository. Empty when there is none."
                                ),
                            ])
                        ),
                        (
                            "visibility",
                            .object([
                                ("type", "string"), ("enum", .array(["public", "private", "internal"])),
                                (
                                    "description",
                                    "Where it is held: needed for a repository the inventory does not hold yet; for one it holds, it changes only the visibility, and without it the visibility stays."
                                ),
                            ])
                        ),
                        (
                            "archived",
                            .object([
                                ("type", "boolean"),
                                ("description", "Whether it is archived: for a repository the inventory does not hold yet, not archived when absent; for one it holds, without it what is held stays."),
                            ])
                        ),
                        (
                            "formerly",
                            .object([("type", "string"), ("description", "For a renamed repository, the owner/name the inventory still holds it under: its row moves to the new name.")])
                        ),
                    ])
                ),
            ])
            return ModelContextProtocol.Server.Tool(
                name: "census_state",
                description:
                    "States what census's inventory holds of repositories: each one's class, README family, platforms, Embedded target, a fork's upstream, the version it matches, the commit it was measured at before gutting (baseline), its upstream's newest version, the counts of its upstream's tests and its accepted differences, a fork's tags on its upstream's history, the organization it belongs in, the layer of a platform package, how its CI runs, the words that name a private one (names), and its exceptions, each from one kind of check with the open issue that ends it. Each field a row names takes its value; each field it does not name keeps what was stated of it. A field named as null, an empty text or an empty list clears it. A repository the inventory does not hold yet needs its visibility and whether it is archived; a renamed one needs the name it had instead (formerly), and keeps its one row.",
                input: .object([
                    ("type", "object"),
                    ("required", .array(["repositories"])),
                    ("properties", .object([("repositories", .object([("type", "array"), ("items", row)]))])),
                ]),
                environment: .modified,
                call: { arguments in
                    var statements: [(GitHub.Repository.Slug, Census.Repository.Statement.Change)] = []
                    var placing: [Census.Placement.Change] = []
                    var renames: [Census.Placement.Rename] = []
                    for (index, row) in (arguments["repositories"].array ?? []).enumerated() {
                        guard let repository = GitHub.Repository.Slug(Swift.String(row["repository"])) else {
                            return failure("repository \(index) is no owner/name")
                        }
                        do throws(Census.Inventory.Error) {
                            statements.append((repository, try Census.Repository.Statement.Change(row, of: repository)))
                        } catch {
                            return failure("\(error)")
                        }
                        let visibility = GitHub.Repository.Visibility(rawValue: Swift.String(row["visibility"]))
                        let archived = Bool(row["archived"])
                        if visibility != nil || archived != nil {
                            placing.append(.init(repository: repository, visibility: visibility, archived: archived))
                        }
                        if row["formerly"].isString {
                            guard let former = GitHub.Repository.Slug(Swift.String(row["formerly"])) else {
                                return failure("formerly of repository \(index) is no owner/name")
                            }
                            renames.append(.init(of: former, to: repository))
                        }
                    }
                    guard !statements.isEmpty else { return failure("repositories names none") }
                    do throws(Census.Writing.Fault) {
                        switch try await state(statements, placing, renames) {
                        case .success(let count):
                            return ModelContextProtocol.Tool.Call.Result(value: .object([("stated", .number(count))]), layout: .indented)

                        case .failure(let refusal):
                            return failure("\(refusal)")
                        }
                    } catch {
                        return failure(error.answer(writing: "census's inventory"))
                    }
                }
            )
        }
    }

    extension Census.MCP {
        public static func judge(_ judge: @escaping Census.Writing.Judge) -> ModelContextProtocol.Server.Tool {
            let row: JSON = .object([
                ("type", "object"),
                ("required", .array(["report", "verdict", "reason"])),
                (
                    "properties",
                    .object([
                        (
                            "report",
                            .object([
                                ("type", "string"), ("enum", .array(Census.Verdict.Report.allCases.map { .string($0.description) })),
                                (
                                    "description",
                                    "namesake: one type of census_namesakes; shape: one group of census_shapes; general body, unlinked parts, body copy, repeated passage, shared passage, lower passage and shared number: one finding of census_findings; thinning: one repository of census_thinning."
                                ),
                            ])
                        ),
                        (
                            "repository",
                            .object([("type", "string"), ("description", "For a namesake: owner/name of the repository that declares the type. For thinning: owner/name of the repository.")])
                        ),
                        ("path", .object([("type", "string"), ("description", "For a namesake: the type's path, such as Eigen.Pair.")])),
                        ("kind", .object([("type", "string"), ("description", "For a shape: its kind, struct or enum.")])),
                        ("shape", .object([("type", "string"), ("description", "For a shape: its text, as census_shapes gives it.")])),
                        ("package", .object([("type", "string"), ("description", "For a finding: its package, as census_findings gives it.")])),
                        ("detail", .object([("type", "string"), ("description", "For a finding: its detail, as census_findings gives it.")])),
                        ("destination", .object([("type", "string"), ("description", "For moves: the package the code moves to, as owner/name.")])),
                        (
                            "issue",
                            .object([
                                ("type", "string"),
                                ("description", "For an exception: the open issue that ends it, as owner/name#number. For rule: the issue that improves the rule."),
                            ])
                        ),
                        ("who", .object([("type", "string"), ("description", "For an exception: who gave it.")])),
                        (
                            "verdict",
                            .object([
                                ("type", "string"), ("enum", .array(Census.Verdict.Judgement.allCases.map { .string($0.description) })),
                                (
                                    "description",
                                    "For a namesake or a shape, duplicate: it repeats a type the fleet holds, and a job removes it; different: it differs in meaning and stays. For a finding or thinning, moves, splits, connects (the part stays and gets its link to the rest) or removed: what will be done; the finding counts until it is gone. rule: the rule is wrong, and a job or an issue improves it. exception: it is counted apart while its issue is open."
                                ),
                            ])
                        ),
                        ("job", .object([("type", "integer"), ("description", "The number of the job in the coordination that does it; a duplicate needs one.")])),
                        ("reason", .object([("type", "string"), ("description", "Why, in one sentence.")])),
                    ])
                ),
            ])
            return ModelContextProtocol.Server.Tool(
                name: "census_verdict",
                description:
                    "States the verdict on types that census_namesakes or census_shapes lists, on findings of the rules general body, unlinked parts, body copy, repeated passage, shared passage, lower passage and shared number, and on repositories census_thinning lists, in the place of an earlier verdict on the same thing: for a type, a duplicate with the job that removes it, or different in meaning; for a finding, the repair, a wrong rule with what improves it, or an exception with the open issue that ends it. Each with its reason.",
                input: .object([
                    ("type", "object"),
                    ("required", .array(["verdicts"])),
                    ("properties", .object([("verdicts", .object([("type", "array"), ("items", row)]))])),
                ]),
                environment: .modified,
                call: { arguments in
                    var verdicts: [Census.Verdict] = []
                    for (index, row) in (arguments["verdicts"].array ?? []).enumerated() {
                        guard let judgement = Census.Verdict.Judgement(rawValue: Swift.String(row["verdict"])) else {
                            return failure("verdict \(index) is none of " + Census.Verdict.Judgement.allCases.map(\.rawValue).joined(separator: ", "))
                        }
                        let job = Swift.Int(row["job"])
                        let reason = Swift.String(row["reason"])
                        let named = text(row["issue"])
                        let issue = named.flatMap(Census.Exception.Issue.init)
                        if named != nil, issue == nil { return failure("the issue of verdict \(index) is no owner/name#number") }
                        let destination = text(row["destination"]).map { Census.Package.ID($0) }
                        let who = text(row["who"])
                        let verdict: Census.Verdict
                        switch Census.Verdict.Report(rawValue: Swift.String(row["report"])) {
                        case .namesake?:
                            guard let repository = text(row["repository"]), let path = text(row["path"]) else {
                                return failure("verdict \(index) names no repository and path")
                            }
                            verdict = .init(namesake: .init(repository), path: .init(dotted: path), judgement: judgement, job: job.map { Census.Verdict.Job($0) }, reason: reason)

                        case .shape?:
                            guard let kind = Census.Declaration.Kind(rawValue: Swift.String(row["kind"])), let shape = text(row["shape"]) else {
                                return failure("verdict \(index) names no kind and shape")
                            }
                            verdict = .init(shape: kind, text: shape, judgement: judgement, job: job.map { Census.Verdict.Job($0) }, reason: reason)

                        case .thinning?:
                            guard let repository = text(row["repository"]) else { return failure("verdict \(index) names no repository") }
                            verdict = .init(
                                report: .thinning,
                                key: Census.Verdict.key(thinning: .init(repository)),
                                judgement: judgement,
                                job: job.map { Census.Verdict.Job($0) },
                                destination: destination,
                                issue: issue,
                                who: who,
                                reason: reason
                            )

                        case let report?:
                            guard let rule = report.rule, let package = text(row["package"]), let detail = text(row["detail"]) else {
                                return failure("verdict \(index) names no package and detail")
                            }
                            verdict = .init(
                                finding: .init(rule: rule, package: .init(package), detail: detail),
                                judgement: judgement,
                                job: job.map { Census.Verdict.Job($0) },
                                destination: destination,
                                issue: issue,
                                who: who,
                                reason: reason
                            )

                        case nil:
                            return failure("verdict \(index) names no report")
                        }
                        if let refusal = Census.Verdict.refusal(of: verdict) { return failure("verdict \(index): \(refusal)") }
                        verdicts.append(verdict)
                    }
                    guard !verdicts.isEmpty else { return failure("verdicts names none") }
                    do throws(Census.Writing.Fault) {
                        let count = try await judge(verdicts)
                        return ModelContextProtocol.Tool.Call.Result(value: .object([("stated", .number(count))]), layout: .indented)
                    } catch {
                        return failure(error.answer(writing: "census's verdicts"))
                    }
                }
            )
        }
    }

    extension Census.MCP {
        static func failure(_ text: Swift.String) -> ModelContextProtocol.Tool.Call.Result {
            ModelContextProtocol.Tool.Call.Result(value: .object([("error", .string(text))]), outcome: .failed, layout: .indented)
        }

        static func text(_ json: JSON) -> Swift.String? {
            let text = Swift.String(json)
            return text.isEmpty ? nil : text
        }
    }
#endif
