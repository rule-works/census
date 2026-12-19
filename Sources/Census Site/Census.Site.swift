#if Site
    public import Byte
    public import Census
    public import Census_API
    import Census_HTML
    public import Census_Words
    import Census_Routing
    import Census_Inventory
    import HTML
    public import HTML_CSS
    public import HTML_Site
    import JSON
    import Operation
    public import IETF_RFC_9110
    import Tagged

    extension Census {
        // UNFROZEN: The site's settings; gains a field for each new setting.
        public struct Site: Swift.Sendable {
            public let pages: Census.Pages
            public let setting: WHATWG.HTML.Site.Setting
            public let licence: Census.Catalogue.Licence?
            public let words: Census.Words

            public init(pages: Census.Pages, setting: WHATWG.HTML.Site.Setting? = nil, licence: Census.Catalogue.Licence? = nil, words: Census.Words = .english) {
                self.pages = pages
                self.setting = setting ?? Census.HTML.setting(words)
                self.words = words
                self.licence = licence
            }
        }
    }

    extension Census.Site {
        public typealias Answer = IETF.RFC.`9110`.Message.Response<[Byte]>

        public func answer<Content>(_ request: IETF.RFC.`9110`.Message.Request<Content>, in setting: HTML.Site.Setting? = nil) async -> Answer? {
            await Self.answer(self, request, in: setting)
        }

        static func answer<Content>(
            _ site: Self,
            _ request: IETF.RFC.`9110`.Message.Request<Content>,
            in setting: HTML.Site.Setting?
        ) async -> Answer? {
            guard let asked = Census.Pages.Asked(request) else { return nil }
            return await Self.answer(asked, from: site.pages, in: setting ?? site.setting, licence: site.licence, words: site.words)
        }

        public static func answer(
            _ asked: Census.Pages.Asked,
            from pages: Census.Pages,
            in setting: HTML.Site.Setting? = nil,
            licence: Census.Catalogue.Licence? = nil,
            words: Census.Words = .english
        ) async -> Answer {
            let setting = setting ?? Census.HTML.setting(words)
            let json = asked.form == .json
            let eliminate = Census.Pages.Call.Eliminator<Answer>(
                worklist: { application in
                    let worklist = try await application.run(on: pages)
                    guard let repository = application.input.repository else {
                        if json { return Self.copy(JSON(worklist)) }
                        return Self.page(
                            in: setting,
                            words: words,
                            title: words.workList,
                            copy: asked.copy,
                            content: Census.HTML.Worklist(worklist, words: words)
                        )
                    }
                    let checks = try await pages.checks(repository: repository, kind: nil, state: nil)
                    let lint = try await pages.lint(repository: repository, tool: nil)
                    let placement = try await Census.Pages.placed(repository, in: pages)
                    if json { return Self.copy(JSON(worklist, checks: checks, lint: lint, placement: placement)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: words.workListOfTitle(repository.underlying),
                        copy: asked.copy,
                        content: Census.HTML.Repository(worklist, checks: checks, lint: lint, placement: placement, words: words)
                    )
                },
                findings: { application in
                    let findings = try await application.run(on: pages)
                    if json { return Self.copy(JSON(findings: findings)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: application.input.rule.map { words.findingsOfTitle("\($0)") } ?? words.findings,
                        copy: asked.copy,
                        content: Census.HTML.Findings(findings, words: words)
                    )
                },
                runs: { application in
                    let runs = try await application.run(on: pages)
                    if json { return Self.copy(JSON(runs: runs)) }
                    return Self.page(in: setting, words: words, title: words.runs, copy: asked.copy, content: Census.HTML.Runs(runs, words: words))
                },
                checks: { application in
                    let checks = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(checks: checks)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.repository.map { words.checksOfTitle($0.underlying) } ?? words.checks,
                        copy: asked.copy,
                        content: Census.HTML.Checks(checks, words: words)
                    )
                },
                lint: { application in
                    let lint = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(lint: lint)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.repository.map { words.lintOfTitle($0.underlying) } ?? words.lint,
                        copy: asked.copy,
                        content: Census.HTML.Lint(lint, words: words)
                    )
                },
                rules: { application in
                    let rules = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(rules: rules)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.rule.map { words.lintRuleTitle($0) } ?? input.repository.map { words.lintRulesOfTitle($0.underlying) } ?? words.lintRules,
                        copy: asked.copy,
                        content: Census.HTML.Rules(rules, words: words)
                    )
                },
                sweeps: { application in
                    let sweeps = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(sweeps: sweeps)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.sweep.map { words.sweepTitle("\($0.underlying)") } ?? words.sweeps,
                        copy: asked.copy,
                        content: Census.HTML.Sweeps(sweeps, words: words)
                    )
                },
                plans: { application in
                    Self.copy(JSON(plans: try await application.run(on: pages)))
                },
                harness: { application in
                    let harness = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(harness: harness)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.repository.map { words.harnessOfTitle($0.underlying) } ?? words.harness,
                        copy: asked.copy,
                        content: Census.HTML.Harness(harness, words: words)
                    )
                },
                loosenings: { application in
                    let loosenings = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(loosenings: loosenings)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.repository.map { words.loosenedTestsOfTitle($0.underlying) } ?? words.loosenedTests,
                        copy: asked.copy,
                        content: Census.HTML.Loosenings(loosenings, words: words)
                    )
                },
                traits: { application in
                    let traits = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(traits: traits)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: words.traitsOfTitle(input.repository.underlying),
                        copy: asked.copy,
                        content: Census.HTML.Traits(traits, words: words)
                    )
                },
                burden: { application in
                    let burdens = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(burdens: burdens)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.repository.map { words.burdenOfTitle($0.underlying) } ?? words.burden,
                        copy: asked.copy,
                        content: Census.HTML.Burden(burdens, words: words)
                    )
                },
                counts: { application in
                    let allocations = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(allocations: allocations)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.repository.map { words.allocationCountsOfTitle($0.underlying) } ?? words.allocationCounts,
                        copy: asked.copy,
                        content: Census.HTML.Counts(allocations, words: words)
                    )
                },
                ready: { application in
                    let ready = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(ready: ready)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.repository.map { words.readinessOfTitle($0.underlying) } ?? words.readiness,
                        copy: asked.copy,
                        content: Census.HTML.Ready(ready, words: words)
                    )
                },
                results: { application in
                    let results = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(results: results)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: words.resultsOfTitle(input.repository.underlying),
                        copy: asked.copy,
                        content: Census.HTML.Results(results, words: words)
                    )
                },
                days: { application in
                    let days = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(days: days)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: words.daysOfTitle(input.repository.underlying),
                        copy: asked.copy,
                        content: Census.HTML.Days(days, words: words)
                    )
                },
                catalogue: { application in
                    let catalogue = try await application.run(on: pages)
                    let input = application.input
                    let found = try await Self.found(in: pages)
                    let organizations = Census.HTML.Catalogue.organizations(of: found)
                    if let organization = asked.organization {
                        guard organizations.contains(where: { $0.underlying.lowercased() == organization.underlying.lowercased() })
                        else { throw Census.Absence.notFound }
                        let members = Census.HTML.Catalogue.members(of: found, in: organization, name: input.name)
                        if json { return Self.copy(JSON(placement: members)) }
                        let whole = try await pages.catalogue(stated: nil, name: nil)
                        return Self.page(
                            in: setting,
                            words: words,
                            title: words.packages,
                            copy: Census.Pages.Page.catalogue(nil, input.name, .init(organization: organization)).copy,
                            tabs: false,
                            content: Census.HTML.Catalogue(
                                whole,
                                of: whole,
                                name: input.name,
                                organizations: organizations,
                                organization: organization,
                                members: members,
                                words: words
                            )
                        )
                    }
                    let shown = asked.platform.map { catalogue.filtered(platform: $0) } ?? catalogue
                    if json { return Self.copy(JSON(catalogue: shown)) }
                    let whole = input.stated == nil && input.name == nil ? catalogue : try await pages.catalogue(stated: nil, name: nil)
                    return Self.page(
                        in: setting,
                        words: words,
                        title: words.packages,
                        copy: asked.copy,
                        tabs: false,
                        content: Census.HTML.Catalogue(
                            shown,
                            of: whole,
                            class: input.stated,
                            name: input.name,
                            platform: asked.platform,
                            order: asked.order ?? .name,
                            organizations: organizations,
                            words: words
                        )
                    )
                },
                entry: { application in
                    let entry = try await application.run(on: pages)
                    if json { return Self.copy(JSON(entry, licence: licence)) }
                    let checks = try await pages.checks(repository: entry.repository, kind: nil, state: nil)
                    let lint = try await pages.lint(repository: entry.repository, tool: nil)
                    let placement = try await Census.Pages.placed(entry.repository, in: pages)
                    return Self.page(
                        in: setting,
                        words: words,
                        title: entry.name,
                        copy: Census.Pages.Page.entry(entry.repository).copy,
                        tabs: false,
                        content: Census.HTML.Entry(entry, licence: licence, checks: checks, lint: lint, placement: placement, words: words)
                    )
                },
                status: { application in
                    let status = try await application.run(on: pages)
                    if json { return Self.copy(JSON(status: status)) }
                    let catalogue = try await pages.catalogue(stated: nil, name: nil)
                    return Self.page(
                        in: setting,
                        words: words,
                        title: words.status,
                        copy: asked.copy,
                        current: Census.Pages.Page.status.address,
                        content: Census.HTML.Status(status, catalogue: catalogue, words: words)
                    )
                },
                placement: { application in
                    let placement = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(placement: placement)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.owner.map { words.placementOfTitle($0.underlying) } ?? words.placement,
                        copy: asked.copy,
                        content: Census.HTML.Placement(placement, words: words)
                    )
                },
                thinning: { application in
                    let thinning = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(thinning: thinning)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.repository.map { words.thinningOfTitle($0.underlying) } ?? words.thinning,
                        copy: asked.copy,
                        content: Census.HTML.Thinning(thinning, words: words)
                    )
                },
                shapes: { application in
                    let shapes = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(shapes: shapes)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.repository.map { words.shapesOfTitle($0.underlying) } ?? words.shapes,
                        copy: asked.copy,
                        content: Census.HTML.Shapes(shapes, words: words)
                    )
                },
                locks: { application in
                    let locks = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(locks: locks)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.repository.map { words.locksOfTitle($0.underlying) } ?? words.locks,
                        copy: asked.copy,
                        content: Census.HTML.Locks(locks, words: words)
                    )
                },
                namesakes: { application in
                    let namesakes = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(namesakes: namesakes)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.atom.map { words.namesakesOfTitle($0.underlying) } ?? words.namesakes,
                        copy: asked.copy,
                        content: Census.HTML.Namesakes(namesakes, words: words)
                    )
                },
                settled: { application in
                    let settled = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(settled: settled)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.repository.map { words.settledTypesOfTitle($0.underlying) } ?? words.settledTypes,
                        copy: asked.copy,
                        content: Census.HTML.Settled(settled, words: words)
                    )
                },
                roles: { application in
                    let roles = try await application.run(on: pages)
                    let input = application.input
                    if json { return Self.copy(JSON(roles: roles)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: input.role.map { words.rolesForTitle($0) } ?? words.roles,
                        copy: asked.copy,
                        content: Census.HTML.Roles(roles, words: words)
                    )
                },
                symbols: { application in
                    let interface = try await application.run(on: pages)
                    if json { return Self.copy(JSON(interface)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: words.interfaceOfTitle(interface.repository.underlying),
                        copy: Census.Pages.Page.interface(interface.repository).copy,
                        content: Census.HTML.Interface(interface, words: words)
                    )
                },
                declarations: { application in
                    let matches = try await application.run(on: pages)
                    if json { return Self.copy(JSON(matches)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: words.declarationsHoldingTitle(matches.words.joined(separator: " ")),
                        copy: asked.copy,
                        content: Census.HTML.Declarations(matches, words: words)
                    )
                },
                coverage: { application in
                    let held = try await application.run(on: pages)
                    if json { return Self.copy(JSON(held)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: words.coverageOfTitle(held.repository.underlying),
                        copy: Census.Pages.Page.coverage(held.repository).copy,
                        content: Census.HTML.Coverage(held, words: words)
                    )
                },
                conformances: { application in
                    let held = try await application.run(on: pages)
                    if json { return Self.copy(JSON(held)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: words.conformancesOfTitle(held.repository.underlying),
                        copy: Census.Pages.Page.conformances(held.repository).copy,
                        content: Census.HTML.Conformances(held, words: words)
                    )
                },
                unused: { application in
                    let held = try await application.run(on: pages)
                    if json { return Self.copy(JSON(held)) }
                    return Self.page(
                        in: setting,
                        words: words,
                        title: words.unusedPublicNamesOfTitle(held.repository.underlying),
                        copy: Census.Pages.Page.unused(held.repository).copy,
                        content: Census.HTML.Unused(held, words: words)
                    )
                }
            )
            do {
                return try await eliminate(asked.call)
            } catch Census.Absence.notFound {
                return Self.refusal(.notFound, "not held by the census", json: json)
            } catch {
                return Self.refusal(.serviceUnavailable, "the census could not be read just now; try again", json: json)
            }
        }
    }

    extension Census.Site {
        static let caching = "public, max-age=60, stale-while-revalidate=300"

        static func found(in pages: Census.Pages) async throws(Census.Absence) -> [Census.Placement] {
            do throws(Census.Absence) {
                return try await pages.placement(owner: nil, repository: nil).filter(\.isFound)
            } catch .notFound {
                return []
            }
        }

        static func copy(_ json: JSON) -> Answer {
            answer(.ok, type: "application/json", bytes: [Byte](utf8: json.serialize()))
        }

        static func page(
            in setting: HTML.Site.Setting,
            words: Census.Words,
            title: Swift.String,
            copy: Swift.String,
            current: Swift.String = Census.Pages.address(catalogue: nil),
            tabs: Swift.Bool = true,
            content: some HTML.View & Sendable
        ) -> Answer {
            let document = Census.HTML.Document(title: title, copy: copy, setting: setting, words: words, current: current, tabs: tabs, content: content)
            let bytes = Swift.Array(ContiguousArray<Byte>(document, configuration: nil))
            guard case .member = setting.frame.sidebar.person else { return answer(.ok, type: "text/html; charset=utf-8", bytes: bytes) }
            return answer(.ok, type: "text/html; charset=utf-8", bytes: bytes, storing: "no-store")
        }

        static func refusal(_ status: IETF.RFC.`9110`.Status, _ reason: Swift.String, json: Swift.Bool) -> Answer {
            if json { return answer(status, type: "application/json", bytes: [Byte](utf8: JSON.object([("error", .string(reason))]).serialize())) }
            return answer(status, type: "text/plain; charset=utf-8", bytes: [Byte](utf8: reason))
        }

        static func answer(_ status: IETF.RFC.`9110`.Status, type: Swift.String, bytes: [Byte], storing: Swift.String = caching) -> Answer {
            var headers: IETF.RFC.`9110`.Message.Headers = [
                IETF.RFC.`9110`.Field(name: .contentType, value: IETF.RFC.`9110`.Field.Value(unchecked: type))
            ]
            if status == .ok {
                headers.append(IETF.RFC.`9110`.Field(name: .cacheControl, value: IETF.RFC.`9110`.Field.Value(unchecked: storing)))
            }
            return Answer(status: status, headers: headers, content: bytes)
        }
    }
#endif
