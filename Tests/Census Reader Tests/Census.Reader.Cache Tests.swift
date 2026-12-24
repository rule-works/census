#if Reader && Store && Rules
    import Async_Fanout
    import Census
    import File_System
    import File_System_Test_Support
    import Git
    import Git_Client
    import GitHub_API
    import JSON
    import Path
    import Tagged
    import Testing
    import Time

    @testable import Census_Reader

    @Suite(.timeLimit(.minutes(1))) struct `Census.Reader.Cache Tests` {
        typealias Fleet = `Census.Reader Tests`

        @Test func `a roster is its names, each once, without empty lines and comments`() throws {
            let roster = try Census.Reader.Roster(lines: "# invented\ninvented/swift-alpha\n\n  invented/swift-beta  \ninvented/swift-alpha\n")
            #expect(roster.repositories == [.init(owner: "invented", name: "swift-alpha"), .init(owner: "invented", name: "swift-beta")])
            #expect(try (roster + Census.Reader.Roster(names: ["invented/swift-beta", "invented/gamma"])).repositories.count == 3)
            #expect(throws: Census.Reader.Error.roster("no-owner")) { try Census.Reader.Roster(names: ["no-owner"]) }
        }

        @Test func `a local mirror stands for the repository its last two segments name, and no other host does`() {
            #expect(GitHub.API.Repository.Slug(mirror: "file:///invented/remotes/invented/swift-alpha.git") == .init(owner: "invented", name: "swift-alpha"))
            #expect(GitHub.API.Repository.Slug(mirror: "/invented/remotes/invented/swift-alpha/") == .init(owner: "invented", name: "swift-alpha"))
            #expect(GitHub.API.Repository.Slug(mirror: #"file://D:\invented\remotes/invented/swift-alpha.git"#) == .init(owner: "invented", name: "swift-alpha"))
            #expect(GitHub.API.Repository.Slug(mirror: #"D:\invented\remotes\invented\swift-alpha\"#) == .init(owner: "invented", name: "swift-alpha"))
            #expect(GitHub.API.Repository.Slug(mirror: "https://invented.example/invented/swift-alpha.git") == nil)
            #expect(GitHub.API.Repository.Slug(mirror: "/swift-alpha.git") == nil)
            #expect(GitHub.API.Repository.Slug(origin: "https://invented.example/invented/swift-alpha.git") == nil)
            #expect(GitHub.API.Repository.Slug(origin: "git@github.com:invented/swift-alpha.git") == .init(owner: "invented", name: "swift-alpha"))
        }

        @Test func `a clone is made shallow at the remote's head, left when nothing moved, and fast-forwarded when it did`() async throws {
            try await File.Directory.temporary { scratch in
                let remotes = File.Directory(try Fleet.path("\(scratch.path.string)/remotes"))
                let slug: GitHub.API.Repository.Slug = .init(owner: "invented", name: "swift-alpha")
                _ = try Fleet.repository(slug, holding: [("alpha.txt", "one\n")], under: remotes, suffix: ".git")
                let remote = try Fleet.path("\(remotes.path.string)/\(slug).git")
                let git = Git.Client()
                try File(try Fleet.path("\(remote.string)/alpha.txt")).write.atomic("two\n")
                try git.add(["alpha.txt"], at: remote)
                let first = try git.commit(message: "invented", at: remote)

                let cache = Census.Reader.Cache(
                    directory: try Fleet.path("\(scratch.path.string)/cache"),
                    remote: "file://\(remotes.path.string)/"
                )
                let roster = Census.Reader.Roster([slug])
                let fanout = Async.Fanout(jobs: 2)
                #expect(try await cache.fetch(roster, fanout: fanout) == [.init(repository: slug, head: first, change: .cloned)])
                let clone = try Fleet.path("\(cache.directory.string)/\(slug)")
                #expect(try git.count(of: "HEAD", at: clone) == 1)
                #expect(try git.status(at: clone).isEmpty)
                #expect(GitHub.API.Repository.Slug(origin: try git.remote("origin", at: clone)) == slug)
                #expect(try await cache.fetch(roster, fanout: fanout) == [.init(repository: slug, head: first, change: .unchanged)])

                try File(try Fleet.path("\(remote.string)/alpha.txt")).write.atomic("three\n")
                try git.add(["alpha.txt"], at: remote)
                let second = try git.commit(message: "invented", at: remote)
                let forwarded = try await cache.fetch(roster, fanout: fanout)
                #expect(forwarded == [.init(repository: slug, head: second, change: .forwarded)])
                #expect(try git.head(at: clone) == second)
                #expect(try git.status(at: clone).isEmpty)
                #expect(forwarded.map { JSON($0).serialize() } == [#"{"repository":"invented/swift-alpha","head":"\#(second.rawValue)","change":"forwarded"}"#])
            }
        }

        @Test func `a repository is fetched at a commit named, though its branch moved on`() throws {
            try File.Directory.temporary { scratch in
                let remotes = File.Directory(try Fleet.path("\(scratch.path.string)/remotes"))
                let slug: GitHub.API.Repository.Slug = .init(owner: "invented", name: "swift-alpha")
                let first = try Fleet.repository(slug, holding: [("alpha.txt", "one\n")], under: remotes, suffix: ".git")
                let remote = try Fleet.path("\(remotes.path.string)/\(slug).git")
                let git = Git.Client()
                try git.configure("uploadpack.allowAnySHA1InWant", "true", at: remote)
                try File(try Fleet.path("\(remote.string)/alpha.txt")).write.atomic("two\n")
                try git.add(["alpha.txt"], at: remote)
                let second = try git.commit(message: "invented", at: remote)

                let cache = Census.Reader.Cache(directory: try Fleet.path("\(scratch.path.string)/cache"), remote: "file://\(remotes.path.string)/")
                #expect(try cache.fetch(slug, at: first) == .init(repository: slug, head: first, change: .cloned))
                let clone = try Fleet.path("\(cache.directory.string)/\(slug)")
                #expect(try git.head(at: clone) == first)
                #expect(try git.status(at: clone).isEmpty)
                #expect(try cache.fetch(slug, at: second).head == second)
                let absent = try #require(Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40)))
                #expect(throws: Census.Reader.Error.self) { try cache.fetch(slug, at: absent) }
            }
        }

        @Test func `a repository that cannot be fetched fails the fetch and is named, after the others were fetched`() async throws {
            try await File.Directory.temporary { scratch in
                let remotes = File.Directory(try Fleet.path("\(scratch.path.string)/remotes"))
                let head = try Fleet.repository(.init(owner: "invented", name: "swift-alpha"), holding: [("alpha.txt", "one\n")], under: remotes, suffix: ".git")
                let cache = Census.Reader.Cache(
                    directory: try Fleet.path("\(scratch.path.string)/cache"),
                    remote: "file://\(remotes.path.string)/"
                )
                let roster = try Census.Reader.Roster(names: ["invented/missing", "invented/swift-alpha"])
                do {
                    _ = try await cache.fetch(roster, fanout: .init(jobs: 2))
                    Issue.record("a missing remote was fetched")
                } catch let error as Census.Reader.Error {
                    guard case .unfetched(let reasons) = error else {
                        Issue.record("\(error)")
                        return
                    }
                    #expect(reasons.count == 1)
                    #expect(reasons.first?.hasPrefix("invented/missing: git clone failed") == true)
                }
                #expect(try Git.Client().head(at: try Fleet.path("\(cache.directory.string)/invented/swift-alpha")) == head)
                #expect(cache.strays(beyond: Census.Reader.Roster([.init(owner: "invented", name: "missing")])) == ["invented/swift-alpha"])
                #expect(cache.strays(beyond: roster) == [])
            }
        }

        @Test func `a repository read beside what it depends on resolves its names, and stands alone in the reading`() async throws {
            func manifest(_ name: Swift.String, on dependency: Swift.String? = nil) -> (path: Swift.String, text: Swift.String) {
                let packages = dependency.map { #".package(url: "https://github.com/invented/\#($0)", branch: "main")"# } ?? ""
                let products = dependency.map { #".product(name: "\#($0)", package: "\#($0)")"# } ?? ""
                return (
                    "Package.swift",
                    """
                    // swift-tools-version: 6.4
                    import PackageDescription

                    let package = Package(
                        name: "\(name)",
                        products: [.library(name: "\(name)", targets: ["\(name)"])],
                        dependencies: [\(packages)],
                        targets: [.target(name: "\(name)", dependencies: [\(products)])]
                    )

                    """
                )
            }
            try await File.Directory.temporary { scratch in
                let remotes = File.Directory(try Fleet.path("\(scratch.path.string)/remotes"))
                let slugs = ["alpha", "beta", "gamma", "delta"].map { GitHub.API.Repository.Slug(owner: "invented", name: .init($0)) }
                let files: [[(path: Swift.String, text: Swift.String)]] = [
                    [manifest("alpha", on: "beta"), ("Sources/alpha/Alpha.swift", "import beta\nimport gamma\n\nextension Beta {}\nextension Gamma {}\n")],
                    [manifest("beta", on: "gamma"), ("Sources/beta/Beta.swift", "public enum Beta {}\n")],
                    [manifest("gamma"), ("Sources/gamma/Gamma.swift", "public enum Gamma {}\n")],
                    [manifest("delta"), ("Sources/delta/Delta.swift", "public enum Delta {}\n")],
                ]
                for (slug, held) in zip(slugs, files) { _ = try Fleet.repository(slug, holding: held, under: remotes, suffix: ".git") }
                let cache = Census.Reader.Cache(directory: try Fleet.path("\(scratch.path.string)/cache"), remote: "file://\(remotes.path.string)/")
                let fanout = Async.Fanout(jobs: 2)
                let roster = Census.Reader.Roster([slugs[0]])
                _ = try await cache.fetch(roster, fanout: fanout)
                let peers = try await cache.peers(of: roster, in: .init(slugs), fanout: fanout)
                #expect(peers.repositories == [slugs[1], slugs[2]])
                #expect(try await cache.peers(of: roster, in: roster, fanout: fanout).repositories.isEmpty)

                let read = try await Census.Reader.reading(
                    .init(root: cache.directory.string, output: "\(scratch.path.string)/output", fanout: fanout),
                    name: "invented",
                    at: .init(secondsSinceUnixEpoch: 0)
                ).reading.keeping { $0 == "invented/alpha" }
                #expect(read.revisions.map(\.revision.repository.id) == ["invented/alpha"])
                #expect(read.resolved.map(\.type.description) == ["Beta", "Gamma"])
                #expect(read.resolved.map(\.declaring.package) == ["invented/beta", "invented/gamma"])
                #expect(read.unresolved.isEmpty)
            }
        }
    }
#endif
