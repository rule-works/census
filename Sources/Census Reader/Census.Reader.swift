#if Reader
    internal import Async_Fanout
    public import Census
    internal import Census_Inventory
    internal import File_System
    internal import Git
    internal import Git_Client
    internal import GitHub_API
    internal import Package_Manager
    internal import Package_Manager_Model
    internal import Path
    internal import Sweep
    internal import Tagged
    public import Time

    extension Census {
        public enum Reader {}
    }

    extension Census.Reader {
        public static func run(
            _ configuration: Configuration,
            name: Swift.String,
            at: Time.Instant,
            progress: @escaping @Sendable (Swift.String) -> Void = { _ in }
        ) async throws(Census.Reader.Error) -> Summary {
            let (reading, summary) = try await Self.reading(configuration, name: name, at: at, progress: progress)
            let output: File.Directory
            do throws(File.Path.Error) {
                output = File.Directory(try File.Path(configuration.output))
            } catch {
                throw .filesystem("cannot write into \(configuration.output): \(error)")
            }
            do throws(Census.Inventory.Error) {
                try Census.Inventory.Tables(reading).write(into: output)
            } catch {
                throw .filesystem("\(error)")
            }
            return summary
        }

        public static func reading(
            _ configuration: Configuration,
            name: Swift.String,
            at: Time.Instant,
            progress: @escaping @Sendable (Swift.String) -> Void = { _ in }
        ) async throws(Census.Reader.Error) -> (reading: Census.Run.Reading, summary: Summary) {
            let root = configuration.root
            let fanout = configuration.fanout
            try Self.create(Self.directory(configuration.output))

            let discovery = Discovery(root: root, excluding: configuration.excluded)
            progress("found \(discovery.packages.count) packages in \(discovery.repositories.count) repositories")

            let read = await fanout.map(discovery.repositories) { repository in
                Self.revision(repository, root: root)
            }
            var revisions: [Census.Revision.Facts] = []
            for (repository, revision) in zip(discovery.repositories, read) {
                guard let revision else { throw .unborn(repository.underlying) }
                revisions.append(revision)
            }
            progress("read \(revisions.count) repositories")

            let scratch = configuration.output + "/.scratch"
            let total = discovery.packages.count
            let indexed = Swift.Array(discovery.packages.enumerated())
            let evaluated = await fanout.map(indexed) { offset, package in
                Self.evaluate(
                    package,
                    root: root,
                    repository: Self.enclosing(package, in: discovery.repositories),
                    scratch: scratch + "/\(offset)"
                )
            } completed: { done in
                if done % 200 == 0 || done == total { progress("evaluated \(done)/\(total) manifests") }
            }
            if let directory = Discovery.path(scratch) {
                do throws(File.System.Delete.Error) {
                    try File.Directory(directory).delete.recursive()
                } catch {}
            }

            var manifests: [Manifest] = []
            var failures: [(package: Census.Package.ID, reason: Swift.String)] = []
            for (package, outcome) in zip(discovery.packages, evaluated) {
                switch outcome {
                case .manifest(let manifest): manifests.append(manifest)
                case .failure(let reason): failures.append((package, reason))
                }
            }
            for index in manifests.indices {
                for target in manifests[index].sources.indices { manifests[index].sources[target].package = index }
            }
            let packages = manifests
            let sources = manifests.flatMap(\.sources)

            let jobs = sources.enumerated().flatMap { offset, target in
                target.files.map { file in (target: offset, file: file) }
            }
            let fileCount = jobs.count
            let facts = await fanout.map(jobs) { job -> Facts? in
                let target = sources[job.target]
                let package = packages[target.package].id
                guard let directory = target.path else { return nil }
                let relative = directory.string == "." ? job.file : directory.string + "/" + job.file
                guard let file = Self.file(relative) else { return nil }
                let location = Walker.Location(package: package, target: target.manifest.name, file: file)
                let absolute = Self.absolute(package.underlying, root: root) + "/" + relative
                return Discovery.path(absolute).flatMap(Discovery.text(at:)).map {
                    Walker.facts(source: $0, at: location, inTest: target.manifest.kind == .test)
                }
            } completed: { done in
                if done % 5000 == 0 || done == fileCount { progress("parsed \(done)/\(fileCount) files") }
            }

            let assembly = Assembly(
                root: root,
                revisions: revisions,
                manifests: manifests,
                sources: sources,
                files: zip(jobs, facts).map { ($0.target, $0.file, $1) },
                failures: failures
            )
            return try assembly.reading(name: name, at: at)
        }

        static func directory(_ text: Swift.String) throws(Census.Reader.Error) -> File.Directory {
            do throws(File.Path.Error) {
                return File.Directory(try File.Path(text))
            } catch {
                throw .filesystem("cannot create \(text): \(error)")
            }
        }

        static func create(_ directory: File.Directory) throws(Census.Reader.Error) {
            do throws(File.System.Create.Directory.Error) {
                try directory.create.recursive()
            } catch {
                throw .filesystem("cannot create \(directory): \(error)")
            }
        }

        static func absolute(_ relative: Swift.String, root: Swift.String) -> Swift.String {
            relative == "." ? root : root + "/" + relative
        }

        static func enclosing(_ package: Census.Package.ID, in repositories: [Census.Repository.ID]) -> Census.Repository.ID {
            func depth(_ repository: Census.Repository.ID) -> Swift.Int { repository.underlying == "." ? 0 : repository.underlying.count }
            let package = package.underlying
            var best: Census.Repository.ID?
            for repository in repositories
            where repository.underlying == "." || package == repository.underlying || package.hasPrefix(repository.underlying + "/") {
                if best.map({ depth(repository) > depth($0) }) ?? true { best = repository }
            }
            return best ?? ""
        }

        static func revision(_ repository: Census.Repository.ID, root: Swift.String) -> Census.Revision.Facts? {
            let git = Git.Client()
            guard let directory = Discovery.path(absolute(repository.underlying, root: root)) else { return nil }
            let head: Git.Object.ID
            do throws(Git.Client.Error) {
                head = try git.head(at: directory)
            } catch {
                return nil
            }
            var origin: GitHub.API.Repository.Slug?
            do throws(Git.Client.Error) {
                origin = GitHub.API.Repository.Slug(origin: try git.remote("origin", at: directory))
            } catch {}
            var dirty = false
            do throws(Git.Client.Error) {
                dirty = !(try git.status(at: directory).isEmpty)
            } catch {}
            return .init(
                revision: .init(
                    repository: .init(id: repository, origin: origin, organization: origin?.owner ?? ""),
                    commit: head,
                    dirty: dirty
                ),
                source: source(of: head, at: directory, in: absolute(repository.underlying, root: root))
            )
        }

        static func source(of head: Git.Object.ID, at directory: File.Path, in root: Swift.String) -> Census.Source? {
            guard let path = Discovery.path(root), let entries = Discovery.entries(at: File.Directory(path)) else { return nil }
            var names = entries.map(\.name).filter { $0.hasPrefix("Package") && $0.hasSuffix(".swift") }.sorted()
            guard !names.isEmpty else { return nil }
            if Discovery.path(root + "/Tests/Package.swift").flatMap(Discovery.text(at:)) != nil { names.append("Tests/Package.swift") }
            var texts: [(name: Swift.String, text: Swift.String)] = []
            let tree: Swift.String
            do throws(Git.Client.Error) {
                let client = Git.Client()
                tree = try client.tree(of: head, at: directory).description
                for name in names {
                    guard let file = Git.Path(rawValue: name), let bytes = try client.contents(of: file, at: head, in: directory) else { continue }
                    texts.append((name, Swift.String(decoding: bytes, as: Swift.UTF8.self)))
                }
            } catch {
                return nil
            }
            let read = Sweep::Sweep.Manifests(
                root: texts.filter { !$0.name.hasPrefix("Tests/") }.map(\.text),
                tests: texts.first { $0.name.hasPrefix("Tests/") }?.text
            )
            do throws(Sweep::Sweep.Release.Error) {
                return .init(
                    content: try Sweep::Sweep.Release.measured.content(tree: tree, manifests: texts),
                    named: read.named.sorted(),
                    tested: read.tested.sorted()
                )
            } catch {
                return nil
            }
        }

        static func file(_ text: Swift.String) -> Path::Path? {
            do throws(Path::Path.Error) {
                return try Path::Path(validating: text)
            } catch {
                return nil
            }
        }

        static func evaluate(
            _ package: Census.Package.ID,
            root: Swift.String,
            repository: Census.Repository.ID,
            scratch: Swift.String
        ) -> Evaluated {
            let directory = absolute(package.underlying, root: root)
            let evaluation: Package.Manifest.Evaluation
            do throws(Package.Manager.Error) {
                let validated: File.Directory
                do throws(File.Path.Error) {
                    validated = File.Directory(try File.Path(directory))
                } catch {
                    return .failure("not a path: \(error)")
                }
                evaluation = try Package.Manager().evaluation(at: validated, timeout: .seconds(180), scratch: scratch)
            } catch {
                return .failure(Self.reason(error))
            }
            let sources = evaluation.targets.map { target in
                let relative = Self.sourceDirectory(target, package: directory)
                let files = relative.isEmpty ? [] : Discovery.swiftFiles(in: directory, target: relative)
                return Sources(package: 0, manifest: target, path: relative.isEmpty ? nil : Self.file(relative), files: files)
            }
            return .manifest(.init(id: package, repository: repository, evaluation: evaluation, sources: sources))
        }

        static func sourceDirectory(_ target: Package.Manifest.Target, package: Swift.String) -> Swift.String {
            if let path = target.path {
                var text = "\(path)"
                if text.hasPrefix("./") { text = Swift.String(text.dropFirst(2)) }
                if text.hasSuffix("/") { text = Swift.String(text.dropLast()) }
                return text.isEmpty ? "." : text
            }
            let name = target.name.underlying
            let parents: [Swift.String] =
                switch target.kind {
                case .test: ["Tests", "Sources", "Source", "src", "srcs"]
                case .plugin: ["Plugins"]
                case .binary: []
                default: ["Sources", "Source", "src", "srcs"]
                }
            for parent in parents where Discovery.path(package + "/" + parent + "/" + name).map(Discovery.isDirectory) ?? false {
                return parent + "/" + name
            }
            return ""
        }

        static func reason(_ error: Package.Manager.Error) -> Swift.String {
            switch error {
            case .command(let termination, let stderr):
                let text = Swift.String(decoding: stderr, as: Swift.UTF8.self)
                let lines = text.split(separator: "\n").map { $0.trimmingCharacters() }.filter { !$0.isEmpty }
                let errors = lines.filter { $0.contains("error:") }
                let chosen = (errors.isEmpty ? Swift.Array(lines.suffix(3)) : Swift.Array(errors.prefix(3)))
                    .joined(separator: " | ")
                let clipped = chosen.count > 600 ? Swift.String(chosen.prefix(600)) + "…" : chosen
                return "dump-package failed (\(termination)): \(clipped)"

            case .timedOut: return "dump-package timed out after 180 seconds"
            case .execution: return "could not start swift"
            case .output: return "dump-package wrote nothing"
            case .manifest: return "dump-package's output did not decode as a manifest evaluation"
            default: return "\(error)"
            }
        }
    }

    extension Swift.String {
        func trimmingSuffix(_ suffix: Swift.String) -> Swift.String {
            Self.trimmingSuffix(self, suffix)
        }

        static func trimmingSuffix(_ text: Self, _ suffix: Swift.String) -> Swift.String {
            var text = text
            while text.hasSuffix(suffix) { text.removeLast(suffix.count) }
            return text
        }
    }

    extension Swift.Substring {
        func trimmingCharacters() -> Swift.String {
            Self.trimmingCharacters(self)
        }

        static func trimmingCharacters(_ text: Self) -> Swift.String {
            var slice = text[...]
            while let first = slice.first, first.isWhitespace { slice.removeFirst() }
            while let last = slice.last, last.isWhitespace { slice.removeLast() }
            return Swift.String(slice)
        }
    }
#endif
