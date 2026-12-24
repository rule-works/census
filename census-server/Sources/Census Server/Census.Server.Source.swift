public import Async_Fanout
public import Census
import Census_Inventory
public import Census_Reader
public import File_System
public import Git
public import GitHub_API
import Thread
public import Time

extension Census.Server {
    public enum Source: Swift.Hashable, Swift.Sendable {
        case heads(Census.Reader.Cache, Census.Reader.Roster, fleet: Census.Reader.Roster)
        case commit(Census.Reader.Cache, GitHub.API.Repository.Slug, Git.Object.ID)
        case checkouts(root: File.Path, excluded: [Swift.String])
        case tables(File.Path)
    }
}

extension Census.Server.Source {
    public func reading(
        name: Swift.String,
        at: Time.Instant,
        scratch: Swift.String,
        fanout: Async.Fanout,
        progress: @escaping @Sendable (Swift.String) -> Void = { _ in }
    ) async throws(Census.Server.Error) -> Census.Run.Reading {
        switch self {
        case .heads(let cache, let roster, let fleet):
            let peers: Census.Reader.Roster
            do throws(Census.Reader.Error) {
                _ = try await cache.fetch(roster, fanout: fanout, progress: progress)
                peers = try await cache.peers(of: roster, in: fleet, fanout: fanout, progress: progress)
            } catch {
                throw .reader(error)
            }
            let checkouts = Self.checkouts(root: cache.directory, excluded: cache.strays(beyond: roster + peers))
            let beside = Swift.Set(peers.repositories.map(\.description))
            return try await checkouts.reading(name: name, at: at, scratch: scratch, fanout: fanout, progress: progress)
                .keeping { !beside.contains($0.underlying) }

        case .commit(let cache, let repository, let commit):
            do throws(Either<Thread.Pool.Error, Census.Reader.Error>) {
                _ = try await Thread.Pool.shared.run { () throws(Census.Reader.Error) in try cache.fetch(repository, at: commit) }
            } catch {
                switch error {
                case .left(let failure): throw .configuration("\(failure)")
                case .right(let failure): throw .reader(failure)
                }
            }
            let checkouts = Self.checkouts(root: cache.directory, excluded: cache.strays(beyond: .init([repository])))
            var reading = try await checkouts.reading(name: name, at: at, scratch: scratch, fanout: fanout, progress: progress)
            reading.apart = true
            return reading

        case .checkouts(let root, let excluded):
            do throws(Census.Reader.Error) {
                let (reading, summary) = try await Census.Reader.reading(
                    .init(root: root.string, output: scratch, excluded: excluded, fanout: fanout),
                    name: name,
                    at: at,
                    progress: progress
                )
                progress(summary.description)
                return reading
            } catch {
                throw .reader(error)
            }

        case .tables(let directory):
            do throws(Either<Thread.Pool.Error, Census.Inventory.Error>) {
                return try await Thread.Pool.shared.run { () throws(Census.Inventory.Error) in
                    try Census.Run.Reading(Census.Inventory.Tables(directory: directory), name: name, at: at)
                }
            } catch {
                throw .tables("\(error)")
            }
        }
    }
}
