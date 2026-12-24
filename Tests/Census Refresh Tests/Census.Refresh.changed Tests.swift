#if Refresh && Rules
    import Byte
    import Census
    import Census_Refresh
    import Census_Store
    import Census_Test_Support
    import GitHub_API
    import HTTP_Client
    import IETF_RFC_9110
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    @Suite struct `Census.Refresh.changed Tests` {
        static func metadata(_ slug: String, id: Int, private isPrivate: Bool = false) -> [Byte] {
            let parts = slug.split(separator: "/")
            let text = """
                {"id":\(id),"node_id":"R_1","name":"\(parts[1])","full_name":"\(slug)","owner":{"login":"\(parts[0])","id":1,"node_id":"O_1",\
                "avatar_url":"https://invented.example/a","gravatar_id":"","url":"https://invented.example/u","html_url":"https://invented.example/h",\
                "type":"Organization","site_admin":false},"html_url":"https://invented.example/h","url":"https://invented.example/u",\
                "description":null,"private":\(isPrivate),"fork":false,"archived":false,"disabled":false,"is_template":false,"has_issues":true,\
                "has_projects":true,"has_downloads":true,"has_wiki":true,"has_pages":false,"allow_forking":true,\
                "visibility":"\(isPrivate ? "private" : "public")","default_branch":"main","topics":[],"stargazers_count":0,"forks_count":0,\
                "open_issues_count":0,"watchers_count":0,"size":0,"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z","pushed_at":null}
                """
            return text.utf8.map { Byte($0) }
        }

        static func event(
            _ action: GitHub.API.Webhook.Repository.Action,
            _ slug: String,
            _ visibility: GitHub.API.Repository.Visibility = .public
        ) -> GitHub.API.Webhook.Repository {
            .init(action: action, id: 42, slug: .init(slug)!, visibility: visibility, archived: false)
        }

        static func refresh(
            answering answers: [String: [Byte]],
            otherwise status: Int = 404
        ) async throws -> (Census.Store<SQLite.Database>, Census.Refresh) {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            let refresh = Census.Refresh(
                database: database,
                source: .init(
                    control: "stack",
                    http: .answered { request in
                        let address = request.target.reference ?? ""
                        for (path, body) in answers where address.hasSuffix(path) { return .init(status: .ok, headers: [], content: body) }
                        return .init(status: .init(status), headers: [], content: [])
                    },
                    token: "invented"
                ),
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            return (store, refresh)
        }

        @Test func `an event asks GitHub by the repository's number and places what it answers, not what the event says`() async throws {
            let (store, refresh) = try await Self.refresh(answering: ["/repositories/42": Self.metadata("stack/beta", id: 42, private: true)])
            #expect(await refresh.changed(Self.event(.created, "stack/alpha")))
            let placements = try await store.placements()
            #expect(placements.map(\.repository.description) == ["stack/beta"])
            #expect(placements.map(\.visibility) == [.private])
            #expect(placements.map(\.id) == [42])
            #expect(await refresh.changed(Self.event(.created, "stack/alpha")) == false)
        }

        @Test func `a repository the shared token may not read is asked for by its name, and another one with that name is not taken for it`() async throws {
            let (read, first) = try await Self.refresh(answering: ["/repos/stack/alpha": Self.metadata("stack/alpha", id: 42, private: true)])
            #expect(await first.changed(Self.event(.deleted, "stack/alpha", .private)))
            #expect(try await read.placements().map(\.repository.description) == ["stack/alpha"])
            let (other, second) = try await Self.refresh(answering: ["/repos/stack/alpha": Self.metadata("stack/alpha", id: 7)])
            #expect(await second.changed(Self.event(.publicized, "stack/alpha")) == false)
            #expect(try await other.placements().isEmpty)
        }

        @Test func `only an answer of not found lets a deletion be believed`() async throws {
            for (status, left) in [(404, 0), (403, 1), (500, 1)] {
                let (store, refresh) = try await Self.refresh(answering: [:], otherwise: status)
                let placed = Census.Placement(repository: .init("stack/alpha")!, visibility: .public, archived: false, id: 42)
                _ = try await store.place(.init(owners: ["stack"], placements: [placed], at: .init(secondsSinceUnixEpoch: 1), complete: true))
                #expect(await refresh.changed(Self.event(.deleted, "stack/alpha")) == (left == 0))
                #expect(try await store.placements().count == left)
            }
        }

        @Test func `what is held is no longer named once a repository is made private`() async throws {
            let (store, refresh) = try await Self.refresh(answering: ["/repositories/42": Self.metadata("stack/alpha", id: 42, private: true)])
            _ = try await store.ingest(
                .init(
                    name: "one",
                    at: .init(secondsSinceUnixEpoch: 1),
                    revisions: [.invented(organization: "stack", name: "alpha", products: ["P"], targets: ["P"], types: ["P"])]
                )
            )
            let placed = Census.Placement(repository: .init("stack/alpha")!, visibility: .public, archived: false, id: 42)
            _ = try await store.place(.init(owners: ["stack"], placements: [placed], at: .init(secondsSinceUnixEpoch: 1), complete: true))
            #expect(try await refresh.held().heads.count == 1)
            #expect(await refresh.changed(Self.event(.privatized, "stack/alpha", .private)))
            #expect(try await refresh.held().heads.isEmpty)
            #expect(try await store.repositories(showing: [.public]).isEmpty)
        }

        @Test func `an event of an owner census does not hold asks nothing`() async throws {
            let (store, refresh) = try await Self.refresh(answering: ["/repositories/42": Self.metadata("stack/alpha", id: 42)])
            #expect(await refresh.changed(Self.event(.created, "elsewhere/alpha")) == false)
            #expect(try await store.placements().isEmpty)
        }
    }
#endif
