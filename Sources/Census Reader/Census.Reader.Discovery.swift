#if Reader
    public import Census
    internal import File_System
    public import Tagged

    extension Census.Reader {
        public struct Discovery: Sendable {
            public var packages: [Census.Package.ID] = []
            public var repositories: [Census.Repository.ID] = []

            public init(root: Swift.String, excluding excluded: [Swift.String]) {
                let excluded = excluded.map { $0.hasSuffix("/") ? Swift.String($0.dropLast()) : $0 }
                var stack = [""]
                while let relative = stack.popLast() {
                    let absolute = relative.isEmpty ? root : root + "/" + relative
                    guard let directory = Self.path(absolute), let entries = Self.entries(at: File.Directory(directory)) else { continue }
                    let name = relative.isEmpty ? "." : relative
                    if entries.contains(where: { $0.name == "Package.swift" && $0.kind == .file }),
                        !relative.split(separator: "/").contains("Sources")
                    {
                        packages.append(.init(name))
                    }
                    if entries.contains(where: { $0.name == ".git" }) {
                        repositories.append(.init(name))
                    }
                    for entry in entries where entry.kind == .directory && !Self.skipped.contains(entry.name) {
                        let child = relative.isEmpty ? entry.name : relative + "/" + entry.name
                        if excluded.contains(where: { child == $0 || child.hasPrefix($0 + "/") }) { continue }
                        stack.append(child)
                    }
                }
                packages.sort { $0.underlying < $1.underlying }
                repositories.sort { $0.underlying < $1.underlying }
            }
        }
    }

    extension Census.Reader.Discovery {
        public static let skipped: Swift.Set<Swift.String> = [
            ".build", ".swiftpm", "checkouts", "DerivedData", ".claude", "node_modules", ".git",
        ]

        static func path(_ text: Swift.String) -> File.Path? {
            do throws(File.Path.Error) {
                return try File.Path(text)
            } catch {
                return nil
            }
        }

        static func entries(at directory: File.Directory) -> [(name: Swift.String, kind: Kind)]? {
            let entries: [File.Directory.Entry]
            do throws(File.Directory.Contents.Error) {
                entries = try File.Directory.Contents.list(at: directory)
            } catch {
                return nil
            }
            return entries.map { entry in
                let kind: Kind =
                    switch entry.type {
                    case .file: .file
                    case .directory: .directory
                    default: .other
                    }
                return (Swift.String(lossy: entry.name), kind)
            }
        }

        static func swiftFiles(in package: Swift.String, target: Swift.String) -> [Swift.String] {
            let directory = package + "/" + target
            var files: [Swift.String] = []
            var stack = [""]
            while let relative = stack.popLast() {
                let absolute = relative.isEmpty ? directory : directory + "/" + relative
                guard let path = Self.path(absolute), let entries = entries(at: File.Directory(path)) else { continue }
                if !relative.isEmpty, entries.contains(where: { $0.name == "Package.swift" && $0.kind == .file }),
                    !(target + "/" + relative).split(separator: "/").contains("Sources")
                {
                    continue
                }
                for entry in entries {
                    let child = relative.isEmpty ? entry.name : relative + "/" + entry.name
                    switch entry.kind {
                    case .directory where !skipped.contains(entry.name): stack.append(child)
                    case .file where entry.name.hasSuffix(".swift"): files.append(child)
                    default: continue
                    }
                }
            }
            return files.sorted()
        }

        static func isDirectory(_ path: File.Path) -> Swift.Bool {
            File(path).stat.isDirectory
        }

        static func text(at path: File.Path) -> Swift.String? {
            do throws(Either<File.System.Read.Full.Error, Never>) {
                return try File(path).read.full { view in
                    var storage = [Swift.UInt8]()
                    storage.reserveCapacity(view.count)
                    for index in view.indices { storage.append(view[index].bitPattern) }
                    return Swift.String(decoding: storage, as: Swift.UTF8.self)
                }
            } catch {
                return nil
            }
        }
    }
#endif
