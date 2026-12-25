#if MCP
    public import Census
    import GitHub_API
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
                version: ModelContextProtocol.Implementation.Version(version),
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
                    and a growth check: red when a target grew by more than the lines rule codes lint allows since the \
                    count held before, in commits that name no open issue, and notrun when no such count is held; \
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
                    census_ready says whether each repository is ready, not ready or rechecking for its tag, at the head the \
                    census read last and the exact inputs it has now, names the packages beneath it that are not ready and when it was last ready, and names what is missing: lint findings, red once the repository was at zero, a check that does not pass, validate not green, a \
                    package cycle it is on, and each finding of unlinked parts or body copy that has no verdict in a repository \
                    that rule once found at zero, a fork's body copy apart; it lists the \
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
                    census_gaps lists the counts in which any fork does more work than its original, worst first; \
                    census_coverage gives which functions of one repository's libraries its tests ran, \
                    and census_conformances which of Sendable, Equatable and Hashable its public value types have, \
                    could have, or state without need; each stands beside the check of its kind. census_tests counts per head which tests one repository lacks and lists its tests that copy one of a package below. census_unused lists \
                    the public names of one repository that no other repository of the fleet uses: a report that gates \
                    nothing.
                    """,
                tools: tools(pages)
            )
        }

        public static func tools(_ pages: Census.Pages) -> [ModelContextProtocol.Server.Tool] {
            ModelContextProtocol.Server.Tool.tools(of: pages, descriptions: descriptions).map { following(renames: dating($0, in: pages), in: pages) }
        }

        public static func tools(_ statements: Census.Statements) -> [ModelContextProtocol.Server.Tool] {
            ModelContextProtocol.Server.Tool.tools(of: statements, descriptions: stating)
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
                guard result.isError != true, let age = await pages.age(question) else { return result }
                let stated: (Swift.String, JSON) = ("as-of", age.json)
                if result.structuredContent != nil, case .text(let body)? = result.content.first {
                    do {
                        if let members = try JSON.parse(body.text).object {
                            let value = JSON.object(members.map { ($0.key, $0.value) } + [stated])
                            result.structuredContent = ModelContextProtocol.Tool.Call.Result(value: value).structuredContent
                        }
                    } catch {
                        return result
                    }
                }
                result.content.append(.text(ModelContextProtocol.Content.Text(JSON.object([stated]).serialize())))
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
        static func text(_ json: JSON) -> Swift.String? {
            let text = Swift.String(json)
            return text.isEmpty ? nil : text
        }
    }
#endif
