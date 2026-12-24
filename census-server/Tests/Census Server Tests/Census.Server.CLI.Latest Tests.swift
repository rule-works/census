import Census
import Census_Inventory
import Census_Server
import Census_Store
import GitHub_API
import JSON
import Process
import SQLite
import SQLite_SQL
import Tagged
import Testing
import Time

@Suite struct `Census.Server.CLI.Latest Tests` {
    @Test func `the forks with an upstream are listed with their latest and nothing else of their statement, and none is removed`() throws {
        let document = try JSON.parse(
            """
            {"owners":["stack-forks","stack"],"placement":[
            {"repository":"stack-forks/swift-tagged","owner":"stack-forks","visibility":"public","archived":false,"class":"fork",
            "description":"A tagged value.","readme":"E","upstream":"https://github.com/outside/swift-tagged","matches":"1.0.0"},
            {"repository":"stack-forks/old","owner":"stack-forks","visibility":"public","archived":true,"class":"fork","upstream":"outside/old"},
            {"repository":"stack-forks/bare","owner":"stack-forks","visibility":"public","archived":false,"class":"fork"},
            {"repository":"stack/alpha","owner":"stack","visibility":"public","archived":false,"class":"atom"}]}
            """
        )
        let forks = Census.Server.CLI.Latest.forks(try Census.Server.Placement.held(document, from: "invented"))
        #expect(forks.map(\.fork.repository.description) == ["stack-forks/swift-tagged"])
        #expect(forks.map(\.upstream) == ["https://github.com/outside/swift-tagged"])
        let stated = Census.Server.CLI.Latest.stating("1.1.0", of: forks[0].fork)
        let listing = Census.Server.CLI.Latest.listing([stated], of: [], at: .init(secondsSinceUnixEpoch: 7))
        let read = try Census.Placement.Listing(parsing: Array(JSON(listing).serialize().utf8))
        #expect(!read.complete)
        #expect(read.owners.map(\.underlying) == ["stack-forks"])
        #expect(read.placements.map(\.description) == ["A tagged value."])
        #expect(read.placements.map(\.statement) == [.init(latest: "1.1.0")])
    }

    @Test func `a fork's statement changed after census latest and census fork read it is kept when they post`() async throws {
        let store = Census.Store(try SQLite.Database())
        try await store.install()
        let slug = GitHub.API.Repository.Slug(owner: "stack-forks", name: "swift-tagged")
        let stated = Census.Repository.Statement(class: .fork, platforms: ["linux"], upstream: "https://github.com/outside/swift-tagged", matches: "1.0.0")
        let placed = Census.Placement(repository: slug, visibility: .public, archived: false, description: "A tagged value.", statement: stated)
        _ = try await store.place(.init(owners: ["stack-forks"], placements: [placed], at: .init(secondsSinceUnixEpoch: 1), complete: true))
        let held = try await store.placements()
        let fork = try #require(Census.Server.CLI.Latest.forks(held).first?.fork)
        let platforms = Census.Repository.Statement.Change(.init(platforms: ["apple", "linux"]), naming: [.platforms])
        #expect(try await store.state([(slug, platforms)], at: .init(secondsSinceUnixEpoch: 2)) == .success(1))
        let latest = Census.Server.CLI.Latest.listing([Census.Server.CLI.Latest.stating("1.1.0", of: fork)], of: held, at: .init(secondsSinceUnixEpoch: 3))
        _ = try await store.place(try Census.Placement.Listing(parsing: Array(JSON(latest).serialize().utf8)))
        let proven = Census.Server.CLI.Fork.stating(tests: 12, passing: 11, readme: nil, of: fork)
        _ = try await store.place(.init(owners: [slug.owner], placements: [proven], at: .init(secondsSinceUnixEpoch: 4), complete: false))
        var expected = stated
        expected.platforms = ["apple", "linux"]
        expected.latest = "1.1.0"
        expected.proof = .init(tests: 12, passing: 11)
        #expect(try await store.placements().map(\.statement) == [expected])
    }

    @Test func `with no fork to state the listing is empty, and a census takes it`() throws {
        let held = Census.Placement(repository: .init(owner: "stack", name: "alpha"), visibility: .public, archived: false, description: nil)
        let listing = Census.Server.CLI.Latest.listing([], of: [held], at: .init(secondsSinceUnixEpoch: 7))
        #expect(listing.placements.isEmpty && !listing.complete)
        let read = try Census.Placement.Listing(parsing: Array(JSON(listing).serialize().utf8))
        #expect(read.placements.isEmpty && read.owners.map(\.underlying) == ["stack"])
        #expect(Census.Server.CLI.Latest.forks([held]).isEmpty)
    }

    @Test func `an upstream is read at its address, and at GitHub when it is an owner and a name`() {
        #expect(Census.Server.CLI.Latest.remote("https://github.com/outside/swift-tagged") == "https://github.com/outside/swift-tagged")
        #expect(Census.Server.CLI.Latest.remote("outside/swift-tagged") == "https://github.com/outside/swift-tagged")
    }

    @Test func `a tag of the fork on the upstream's history is tagged, an annotated tag by its peeled commit`() throws {
        let upstream = Swift.String(repeating: "a", count: 40)
        let own = Swift.String(repeating: "b", count: 40)
        let annotation = Swift.String(repeating: "c", count: 40)
        let advertised = """
            \(own)\trefs/tags/2.0.0
            \(annotation)\trefs/tags/1.17.2
            \(upstream)\trefs/tags/1.17.2^{}
            \(upstream)\trefs/tags/1.0.0

            """
        #expect(
            try Census.Server.CLI.Latest.tagged(Array(advertised.utf8), history: [upstream, annotation])
                == ["1.0.0 \(upstream)", "1.17.2 \(upstream)"]
        )
        #expect(try Census.Server.CLI.Latest.tagged(Array(advertised.utf8), history: [own]) == ["2.0.0 \(own)"])
        #expect(try Census.Server.CLI.Latest.tagged([], history: [upstream]) == [])
    }

    @Test func `the tags of a fork are read against its upstream's history`() throws {
        let root = try Self.run("mktemp", ["-d"]).filter { !$0.isNewline }
        let upstream = "\(root)/upstream"
        let fork = "\(root)/fork"
        let first = try Self.commit("upstream one", in: Self.make(upstream))
        try Self.run("git", ["-C", upstream, "tag", "1.0.0"])
        _ = try Self.commit("upstream two", in: upstream)
        let own = try Self.commit("fork one", in: Self.make(fork))
        try Self.run("git", ["-C", fork, "tag", "-a", "-m", "own", "2.0.0"])
        #expect(try Census.Server.CLI.Latest.tagged(fork: fork, upstream: upstream) == [])
        try Self.run("git", ["-C", fork, "fetch", "--quiet", "--no-tags", upstream, "main:upstream"])
        try Self.run("git", ["-C", fork, "tag", "-a", "-m", "kept", "1.0.0", first])
        #expect(try Census.Server.CLI.Latest.tagged(fork: fork, upstream: upstream) == ["1.0.0 \(first)"])
        #expect(!own.isEmpty)
        try Self.run("rm", ["-rf", root])
    }

    @discardableResult
    static func run(_ executable: Swift.String, _ arguments: [Swift.String]) throws -> Swift.String {
        let output = try Process.Spawn.run(.init(executable: "/usr/bin/env", arguments: [executable] + arguments, stdout: .pipe, stderr: .pipe))
        guard output.status == .exited(code: 0) else {
            throw Census.Server.Error.configuration(Swift.String(decoding: output.stderr ?? [], as: Swift.UTF8.self))
        }
        return Swift.String(decoding: output.stdout ?? [], as: Swift.UTF8.self)
    }

    static func make(_ repository: Swift.String) throws -> Swift.String {
        try run("git", ["init", "--quiet", "-b", "main", repository])
        try run("git", ["-C", repository, "config", "user.name", "fixture"])
        try run("git", ["-C", repository, "config", "user.email", "fixture@example.com"])
        return repository
    }

    static func commit(_ message: Swift.String, in repository: Swift.String) throws -> Swift.String {
        try run("git", ["-C", repository, "commit", "--quiet", "--allow-empty", "-m", message])
        return try run("git", ["-C", repository, "rev-parse", "HEAD"]).filter { !$0.isNewline }
    }
}
