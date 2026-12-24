#if Reader
    public import Async_Fanout
    internal import Cardinal
    public import Census
    public import File_System
    public import Git
    internal import Git_Client
    public import GitHub_API
    internal import Path
    import Product_Macro
    internal import Sweep
    internal import Tagged

    extension Census.Reader {
        @Memberwise
        public struct Cache: Swift.Hashable, Swift.Sendable {
            public var directory: File.Path
            public var remote: Swift.String = "https://github.com/"
        }
    }

    extension Census.Reader.Cache {
        public func fetch(
            _ roster: Census.Reader.Roster,
            fanout: Async.Fanout,
            progress: @escaping @Sendable (Swift.String) -> Void = { _ in }
        ) async throws(Census.Reader.Error) -> [Census.Fetched] {
            try await Self.fetch(self, roster, fanout: fanout, progress: progress)
        }

        public func fetch(_ repository: GitHub.API.Repository.Slug, at commit: Git.Object.ID) throws(Census.Reader.Error) -> Census.Fetched {
            try Census.Reader.create(Census.Reader.directory("\(directory.string)/\(repository.owner.underlying)"))
            do throws(Git.Client.Error) {
                return try Self.fetch(repository, at: commit, into: self)
            } catch {
                throw .unfetched(["\(repository) at \(commit): \(Self.reason(error))"])
            }
        }

        public func peers(
            of roster: Census.Reader.Roster,
            in fleet: Census.Reader.Roster,
            fanout: Async.Fanout,
            progress: @escaping @Sendable (Swift.String) -> Void = { _ in }
        ) async throws(Census.Reader.Error) -> Census.Reader.Roster {
            try await Self.peers(self, of: roster, in: fleet, fanout: fanout, progress: progress)
        }

        public func strays(beyond roster: Census.Reader.Roster) -> [Swift.String] {
            Self.strays(self, beyond: roster)
        }

        func clone(of repository: GitHub.API.Repository.Slug) -> Swift.String {
            Self.clone(self, of: repository)
        }

        static func fetch(
            _ cache: Self,
            _ roster: Census.Reader.Roster,
            fanout: Async.Fanout,
            progress: @escaping @Sendable (Swift.String) -> Void
        ) async throws(Census.Reader.Error) -> [Census.Fetched] {
            let owners = Swift.Set(roster.repositories.map(\.owner.underlying)).sorted()
            for owner in owners { try Census.Reader.create(Census.Reader.directory("\(cache.directory.string)/\(owner)")) }
            let total = roster.repositories.count
            let outcomes = await fanout.map(roster.repositories) { repository -> (fetched: Census.Fetched?, reason: Swift.String) in
                do throws(Git.Client.Error) {
                    return (try Self.fetch(repository, into: cache), "")
                } catch {
                    return (nil, "\(repository): \(Self.reason(error))")
                }
            } completed: { done in
                if done % 50 == 0 || done == total { progress("fetched \(done)/\(total) repositories") }
            }
            let failed = outcomes.filter { $0.fetched == nil }.map(\.reason)
            guard failed.isEmpty else { throw .unfetched(failed) }
            return outcomes.compactMap(\.fetched)
        }

        static func peers(
            _ cache: Self,
            of roster: Census.Reader.Roster,
            in fleet: Census.Reader.Roster,
            fanout: Async.Fanout,
            progress: @escaping @Sendable (Swift.String) -> Void
        ) async throws(Census.Reader.Error) -> Census.Reader.Roster {
            var left: [Swift.String: GitHub.API.Repository.Slug] = [:]
            for repository in fleet.repositories { left[repository.description.lowercased()] = repository }
            for repository in roster.repositories { left[repository.description.lowercased()] = nil }
            var found: [GitHub.API.Repository.Slug] = []
            var named = roster.repositories.reduce(into: Swift.Set<Swift.String>()) { $0.formUnion(Self.named(by: $1, in: cache, nested: true)) }
            while true {
                let next = named.sorted().compactMap { left.removeValue(forKey: $0) }
                guard !next.isEmpty else { break }
                _ = try await Self.fetch(cache, .init(next), fanout: fanout, progress: { _ in })
                found += next
                named = next.reduce(into: []) { $0.formUnion(Self.named(by: $1, in: cache, nested: false)) }
            }
            progress("fetched \(found.count) repositories they depend on")
            return .init(found)
        }

        static func named(by repository: GitHub.API.Repository.Slug, in cache: Self, nested: Swift.Bool) -> Swift.Set<Swift.String> {
            let root = Self.clone(cache, of: repository)
            let packages = nested ? Census.Reader.Discovery(root: root, excluding: []).packages.map(\.underlying) : ["."]
            var named: Swift.Set<Swift.String> = []
            for package in packages {
                let directory = Census.Reader.absolute(package, root: root)
                guard let path = Census.Reader.Discovery.path(directory), let entries = Census.Reader.Discovery.entries(at: File.Directory(path))
                else { continue }
                for entry in entries where entry.name.hasPrefix("Package") && entry.name.hasSuffix(".swift") {
                    guard let text = Census.Reader.Discovery.path(directory + "/" + entry.name).flatMap(Census.Reader.Discovery.text(at:)) else { continue }
                    named.formUnion(Sweep::Sweep.Manifests.repositories(namedIn: text))
                }
            }
            return named
        }

        static func strays(_ cache: Self, beyond roster: Census.Reader.Roster) -> [Swift.String] {
            let named = Swift.Set(roster.repositories.map(\.description))
            return Census.Reader.Discovery(root: cache.directory.string, excluding: []).repositories.map(\.underlying).filter { !named.contains($0) }
        }

        static func clone(_ cache: Self, of repository: GitHub.API.Repository.Slug) -> Swift.String {
            "\(cache.directory.string)/\(repository)"
        }

        static func fetch(_ repository: GitHub.API.Repository.Slug, into cache: Self) throws(Git.Client.Error) -> Census.Fetched {
            let git = Git.Client()
            let text = cache.clone(of: repository)
            guard let directory = Census.Reader.Discovery.path(text) else { throw .object(text) }
            guard let held = Census.Reader.Discovery.path(text + "/.git"), Census.Reader.Discovery.isDirectory(held) else {
                try git.clone("\(cache.remote)\(repository).git", depth: 1 as Cardinal, to: directory)
                return .init(repository: repository, head: try git.head(at: directory), change: .cloned)
            }
            let before = try git.head(at: directory)
            let branch = try git.branch(at: directory)
            let reference: Git.Ref.Name
            do throws(Git.Ref.Name.Error) {
                reference = try Git.Ref.Name("refs/heads/\(branch)")
            } catch {
                throw .object("\(text) is on no branch")
            }
            try git.fetch("origin", ref: reference, at: directory)
            try git.merge("FETCH_HEAD", mode: .fast, at: directory)
            let head = try git.head(at: directory)
            return .init(repository: repository, head: head, change: head == before ? .unchanged : .forwarded)
        }

        static func fetch(
            _ repository: GitHub.API.Repository.Slug,
            at commit: Git.Object.ID,
            into cache: Self
        ) throws(Git.Client.Error) -> Census.Fetched {
            let git = Git.Client()
            let text = cache.clone(of: repository)
            guard let directory = Census.Reader.Discovery.path(text) else { throw .object(text) }
            let held = Census.Reader.Discovery.path(text + "/.git").map(Census.Reader.Discovery.isDirectory) ?? false
            if !held {
                try git.clone("\(cache.remote)\(repository).git", depth: 1 as Cardinal, checkout: .skipped, to: directory)
            }
            let named: Git.Ref.Name
            do throws(Git.Ref.Name.Error) {
                named = try Git.Ref.Name("refs/census/\(commit)")
            } catch {
                throw .object("\(commit)")
            }
            try git.fetch("origin", object: commit, into: named, depth: 1 as Cardinal, at: directory)
            try git.checkout(detached: commit, at: directory)
            return .init(repository: repository, head: try git.head(at: directory), change: held ? .forwarded : .cloned)
        }

        static func reason(_ error: Git.Client.Error) -> Swift.String {
            guard case .command(let arguments, let termination, _, let stderr) = error else { return "\(error)" }
            let lines = Swift.String(decoding: stderr, as: Swift.UTF8.self).split(separator: "\n")
            let last = lines.last.map { $0.trimmingCharacters() } ?? ""
            return "git \(arguments.first ?? "") failed (\(termination)): \(last)"
        }
    }
#endif
