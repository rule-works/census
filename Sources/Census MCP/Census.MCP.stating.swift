#if MCP
    public import Census
    public import Model_Context_Protocol_Server
    public import Model_Context_Protocol_Interface

    extension Census.MCP {
        public static let stating: [ModelContextProtocol.Server.Tool.Description] = [
            ModelContextProtocol.Server.Tool.Description(
                Census.Statements.State.self,
                prefix: "census",
                environment: .modified,
                members: [
                    "repositories.repository": "owner/name of the repository.",
                    "repositories.class":
                        "Its class, for a standard and for what is no atom or composition. census computes atom or composition from what a library takes, and refuses either here.",
                    "repositories.governs": "Whether it governs how the fleet works, as lint, census and the host do, whatever its class: a job that writes only such repositories is process work.",
                    "repositories.readme": "The README's family, a letter such as E.",
                    "repositories.vendor": "The vendor whose API it is an unofficial interface for, such as Stripe; its README then says that it is unofficial and not affiliated.",
                    "repositories.clash":
                        "Other software that declares the module of its first library product, such as Stripe's own iOS SDK; its README then says that the two cannot be linked into one app.",
                    "repositories.platforms": "Such as apple, linux, windows, embedded; none is every platform.",
                    "repositories.embedded-target": "The target the Embedded sweep builds.",
                    "repositories.upstream": "A fork's upstream, as its URL.",
                    "repositories.matches": "The upstream version a fork matches.",
                    "repositories.baseline":
                        "The untouched upstream commit of a thin fork before gutting, with the upstream version it belongs to. One for a new version is added, and the earlier ones stay with their measures; a version stated again takes the new commit, and what was measured at the one before goes. The baseline in use is that of the version under matches. What a sweep or a reading measures at it is kept as the baseline, which census_comparison sets beside the fork's current head. The host starts the sweeps that measure it, once for each platform. Null clears every one.",
                    "repositories.baseline.version": "The upstream version the commit is, such as 6.1.0, as matches states it.",
                    "repositories.baseline.commit": "The whole commit id.",
                    "repositories.ci": "per-issue for reproducers its own workflow runs one by one.",
                    "repositories.role": "The role it holds in the fleet, in a few words, such as: contracts. census_roles answers by it.",
                    "repositories.latest": "The newest version tag of a fork's upstream, such as 1.4.3; census latest states it.",
                    "repositories.organization": "The organization it belongs in, one of the fleet's organizations; its owner is where it is held now.",
                    "repositories.layer":
                        "The layer of a platform package, one that binds an operating system or its standard: standard (iso-9945), retry (posix), system (one system's own calls), joined (one system joined with the retry layer) or kernel (every system under one name). Null when it is no platform package. A package takes no platform package of a higher layer; the lint reads it.",
                    "repositories.upstream-tests": "How many tests of its upstream a fork's latest test run ran; stated with upstream-passing. census fork states it.",
                    "repositories.upstream-passing": "How many of them passed.",
                    "repositories.differences":
                        "The items a fork's README lists under what differs from its upstream, one text each: its accepted differences and, each beginning with fallback and a name in code, the inputs it still sends to its upstream's engine, which are kept apart under fallbacks; census fork reads them.",
                    "repositories.later":
                        "For a package that implements an RFC: each later RFC that replaced or changed it and that was judged, the whole list, one answer per document. Its README then says it, one line for each, and the findings replaced document and changed document no longer name that document. Empty when none was judged.",
                    "repositories.later.document": "The later document, such as RFC 9846.",
                    "repositories.later.follows": "Whether the package does what the later document says; false when it stays with its own document on purpose.",
                    "repositories.later.reason": "Why, on one line.",
                    "repositories.exceptions":
                        "The repository's exceptions, the whole list: each excepts it from one kind of check while its issue is open. An excepted check passes only with one. Empty when it has none.",
                    "repositories.tagged":
                        "The tags of a fork whose commit, annotated tags peeled, is in its upstream's history, each as its name and its commit; empty when it holds none. census latest reads them.",
                    "repositories.names":
                        "The words, besides owner/name, that name a private repository in a text, the whole list: an issue in a public repository may not hold one. Leave out a name that is an ordinary word. Shown to signed-in callers alone, and never for a public repository. Empty when there is none.",
                    "repositories.visibility":
                        "Where it is held, public, private or internal: needed for a repository the inventory does not hold yet; for one it holds, it changes only the visibility, and without it the visibility stays.",
                    "repositories.archived": "Whether it is archived: for a repository the inventory does not hold yet, not archived when absent; for one it holds, without it what is held stays.",
                    "repositories.formerly": "For a renamed repository, the owner/name the inventory still holds it under: its row moves to the new name.",
                    "repositories.exceptions.issue": "The open issue whose work ends the exception, as owner/name#number.",
                    "repositories.exceptions.who": "Who states the exception.",
                ],
                "States what census's inventory holds of repositories: the class of each one that is no atom or composition (census computes those), README family, platforms, Embedded target, a fork's upstream, the version it matches, the commit each version was measured at before gutting (baseline), its upstream's newest version, the counts of its upstream's tests and its accepted differences, a fork's tags on its upstream's history, the organization it belongs in, the layer of a platform package, how its CI runs, the words that name a private one (names), the later RFCs it follows or on purpose does not follow, with the reason (later), and its exceptions, each from one kind of check with the open issue that ends it. Each field a row names takes its value; each field it does not name keeps what was stated of it. A field named as null, an empty text or an empty list clears it. A repository the inventory does not hold yet needs its visibility and whether it is archived; a renamed one needs the name it had instead (formerly), and keeps its one row."
            ),
            ModelContextProtocol.Server.Tool.Description(
                Census.Statements.Judge.self,
                name: "verdict",
                prefix: "census",
                environment: .modified,
                members: [
                    "verdicts.report":
                        "namesake: one type of census_namesakes; shape: one group of census_shapes; general body, unlinked parts, body copy, repeated passage, shared passage, lower passage and shared number: one finding of census_findings; thinning: one repository of census_thinning; conformance: one answer of census_conformances, named by repository, package (its target), path (its type) and detail (its conformance, none for a type that was not asked).",
                    "verdicts.repository": "For a namesake: owner/name of the repository that declares the type. For thinning: owner/name of the repository.",
                    "verdicts.path": "For a namesake: the type's path, such as Eigen.Pair.",
                    "verdicts.kind": "For a shape: its kind, struct or enum.",
                    "verdicts.shape": "For a shape: its text, as census_shapes gives it.",
                    "verdicts.package": "For a finding: its package, as census_findings gives it.",
                    "verdicts.detail": "For a finding: its detail, as census_findings gives it.",
                    "verdicts.destination": "For moves: the package the code moves to, as owner/name.",
                    "verdicts.issue": "For an exception: the open issue that ends it, as owner/name#number. For rule: the issue that improves the rule.",
                    "verdicts.who": "For an exception: who gave it.",
                    "verdicts.verdict":
                        "For a namesake or a shape, duplicate: it repeats a type the fleet holds, and a job removes it; different: it differs in meaning and stays. For a finding or thinning, moves, splits, connects (the part stays and gets its link to the rest) or removed: what will be done; the finding counts until it is gone. rule: the rule is wrong, and a job or an issue improves it. exception: it is counted apart while its issue is open.",
                    "verdicts.job": "The number of the job in the coordination that does it; a duplicate needs one.",
                    "verdicts.reason": "Why, in one sentence.",
                ],
                "States the verdict on types that census_namesakes or census_shapes lists, on findings of the rules general body, unlinked parts, body copy, repeated passage, shared passage, lower passage and shared number, on repositories census_thinning lists, and on a conformance census_conformances lists, in the place of an earlier verdict on the same thing: for a conformance, a refusal, which makes the check pass once every finding and unasked conformance of the repository is refused; for a type, a duplicate with the job that removes it, or different in meaning; for a finding, the repair, a wrong rule with what improves it, or an exception with the open issue that ends it. Each with its reason."
            ),
            ModelContextProtocol.Server.Tool.Description(
                Census.Statements.Launched.self,
                name: "launched",
                prefix: "census",
                environment: .unmodified,
                members: ["repository": "owner/name of the product."],
                "Whether a product has had its public launch, and when: launched is true only where the owner has recorded its launch, and false for every other name, one census does not know included. No tool records a launch: the owner does, with `census launch`."
            ),
        ]
    }
#endif
