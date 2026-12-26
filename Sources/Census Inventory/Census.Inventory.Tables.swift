#if Inventory
    public import Census
    public import File_System
    import JSON
    import Tagged
    import Cardinal
    import Git
    import GitHub_API
    import Package
    import Package_Manager_Model
    import Path
    import Text
    import Version

    extension Census.Inventory {
        @frozen public struct Tables: Sendable {
            @usableFromInline var rows: [Table: Rows]
        }
    }

    extension Census.Inventory.Tables {
        public init(text: [Census.Inventory.Table: Swift.String]) throws(Census.Inventory.Error) {
            rows = [:]
            for (table, text) in text {
                let document: JSON
                do throws(JSON.Error) {
                    document = try JSON.parse(text)
                } catch {
                    throw .malformed(table, "\(error)")
                }
                rows[table] = .read(try Self.rows(of: document, in: table))
            }
        }

        public init(directory: File.Path) throws(Census.Inventory.Error) {
            rows = [:]
            for table in Census.Inventory.Table.allCases {
                let file: File.Path
                do throws(File.Path.Error) {
                    file = try File.Path(validating: "\(directory.string)/\(table.rawValue).json")
                } catch {
                    throw .unreadable(table, "\(error)")
                }
                let bytes: [Byte]
                do throws(File.System.Read.Full.Error) {
                    bytes = try File(file).read.bytes()
                } catch {
                    throw .unreadable(table, "\(error)")
                }
                rows[table] = .written(bytes, 0..<bytes.count)
            }
        }

        public func bytes(of table: Census.Inventory.Table) -> [Swift.UInt8] {
            Self.bytes(self, of: table)
        }

        static func bytes(_ tables: Self, of table: Census.Inventory.Table) -> [Swift.UInt8] {
            if case .written(let document, let range) = tables.rows[table] { return document[range].map(\.bitPattern) + [0x0A] }
            var bytes: [Swift.UInt8] = [0x5B]
            if case .read(let rows) = tables.rows[table] {
                for (offset, row) in rows.enumerated() {
                    bytes.append(contentsOf: offset == 0 ? [0x0A] : [0x2C, 0x0A])
                    bytes.append(contentsOf: row.serialize(as: [Swift.UInt8].self))
                }
            }
            bytes.append(contentsOf: [0x0A, 0x5D, 0x0A])
            return bytes
        }

        public func write(into directory: File.Directory) throws(Census.Inventory.Error) {
            try Self.write(self, into: directory)
        }

        static func write(_ tables: Self, into directory: File.Directory) throws(Census.Inventory.Error) {
            for table in Census.Inventory.Table.allCases {
                let file: File
                let path = "\(directory)/\(table.rawValue).json"
                do throws(File.Path.Error) {
                    file = File(try File.Path(path))
                } catch {
                    throw .unwritable(table, "\(error)")
                }
                do throws(File.System.Write.Atomic.Error) {
                    try file.write.atomic(contentsOf: tables.bytes(of: table).lazy.map { Byte(bitPattern: $0) })
                } catch {
                    throw .unwritable(table, "\(error)")
                }
            }
        }

        static func rows(of document: JSON, in table: Census.Inventory.Table) throws(Census.Inventory.Error) -> [JSON] {
            guard let rows = document.array else { throw .malformed(table, "not an array") }
            return rows
        }
    }

    extension Census.Inventory.Tables {
        public init(_ reading: Census.Run.Reading) {
            typealias Row = [(Swift.String, Census.Inventory.Field)]
            let revisions = reading.revisions
            var packageRank: [Census.Package.ID: Int] = [:]
            for (rank, package) in revisions.flatMap(\.packages).map(\.id).sorted(by: { $0.underlying < $1.underlying }).enumerated() {
                packageRank[package] = rank
            }
            var targetRank: [Census.Package.ID: [Package::Package.Target.Name: Int]] = [:]
            for target in revisions.flatMap(\.targets) where targetRank[target.package]?[target.name] == nil {
                let rank = targetRank[target.package]?.count ?? 0
                targetRank[target.package, default: [:]][target.name] = rank
            }
            func byPackage<Fact>(_ facts: [Fact], _ package: (Fact) -> Census.Package.ID) -> [Fact] {
                facts.enumerated()
                    .sorted { (packageRank[package($0.element)] ?? .max, $0.offset) < (packageRank[package($1.element)] ?? .max, $1.offset) }
                    .map(\.element)
            }
            func byTarget<Fact>(_ facts: [Fact], _ place: (Fact) -> (Census.Package.ID, Package::Package.Target.Name)) -> [Fact] {
                func rank(_ fact: Fact) -> (Int, Int) {
                    let (package, target) = place(fact)
                    return (packageRank[package] ?? .max, targetRank[package]?[target] ?? .max)
                }
                return facts.enumerated()
                    .sorted {
                        let (left, right) = (rank($0.element), rank($1.element))
                        return (left.0, left.1, $0.offset) < (right.0, right.1, $1.offset)
                    }
                    .map(\.element)
            }
            func byFile<Fact>(_ facts: [Fact], _ place: (Fact) -> (Census.Package.ID, Package::Package.Target.Name, Path::Path)) -> [Fact] {
                facts.enumerated()
                    .sorted {
                        let (left, right) = (place($0.element), place($1.element))
                        return (left.0.underlying, left.1.underlying, left.2.string, $0.offset)
                            < (right.0.underlying, right.1.underlying, right.2.string, $1.offset)
                    }
                    .map(\.element)
            }
            func counted(_ rows: [(row: Row, count: Cardinal)]) -> [JSON] {
                var places: [[Census.Inventory.Field]: Int] = [:]
                var merged: [(row: Row, count: Cardinal)] = []
                for entry in rows {
                    let key = entry.row.map(\.1)
                    if let place = places[key] {
                        merged[place].count += entry.count
                    } else {
                        places[key] = merged.count
                        merged.append(entry)
                    }
                }
                return merged.map { JSON($0.row + [("count", .number(Int(clamping: $0.count)))]) }
            }
            func joined(_ list: [Swift.String], _ separator: Swift.String = ",") -> Census.Inventory.Field {
                .text(list.joined(separator: separator))
            }

            var rows: [Census.Inventory.Table: [JSON]] = [:]
            rows[.repositories] = revisions.map { facts in
                let revision = facts.revision
                return JSON([
                    ("path", .text(revision.repository.id.underlying)),
                    ("origin", .text(revision.repository.origin?.description ?? "")),
                    ("organization", .text(revision.repository.organization.underlying)),
                    ("head", .init(word: revision.commit)),
                    ("dirty", .flag(revision.dirty)),
                    ("description", .text(facts.description ?? "")),
                    ("content", .text(facts.source?.content ?? "")),
                    ("named", .text(facts.source?.named.joined(separator: " ") ?? "")),
                    ("tested", .text(facts.source?.tested.joined(separator: " ") ?? "")),
                ])
            }
            var packages: [(package: Census.Package, repository: Census.Repository.ID, targets: Int, products: Int)] = []
            for facts in revisions {
                for package in facts.packages {
                    packages.append(
                        (
                            package, facts.revision.repository.id,
                            facts.targets.count { $0.package == package.id },
                            facts.products.count { $0.package == package.id }
                        )
                    )
                }
            }
            rows[.packages] = byPackage(packages, \.package.id).map { entry in
                JSON([
                    ("package", .text(entry.package.id.underlying)),
                    ("repository", .text(entry.repository.underlying)),
                    ("name", .text(entry.package.name.underlying)),
                    ("nested", .flag(entry.package.isNested)),
                    ("tools_version", .text(entry.package.tools.description)),
                    ("targets", .number(entry.targets)),
                    ("products", .number(entry.products)),
                ])
            }
            rows[.packageDependencies] = byPackage(revisions.flatMap(\.dependencies), \.package).map { dependency in
                JSON([
                    ("package", .text(dependency.package.underlying)),
                    ("identity", .text(dependency.identity.underlying)),
                    ("kind", .init(word: dependency.kind)),
                    ("location", .text(dependency.location)),
                    ("requirement", .text(dependency.requirement)),
                    ("traits", joined(dependency.traits)),
                    ("conditions", joined(dependency.conditions)),
                ])
            }
            rows[.traits] = byPackage(revisions.flatMap(\.traits), \.package).map { trait in
                JSON([
                    ("package", .text(trait.package.underlying)),
                    ("name", .text(trait.name)),
                    ("enables", joined(trait.enables)),
                ])
            }
            rows[.products] = byPackage(revisions.flatMap(\.products), \.package).map { product in
                let (kind, library): (Swift.String, Census.Inventory.Field) =
                    switch product.kind {
                    case .library(let type): ("library", .init(word: type))
                    case .executable: ("executable", .text(""))
                    case .plugin: ("plugin", .text(""))
                    }
                return JSON([
                    ("package", .text(product.package.underlying)),
                    ("name", .text(product.name.underlying)),
                    ("kind", .text(kind)),
                    ("library_type", library),
                    ("targets", joined(product.targets.map(\.underlying))),
                ])
            }
            rows[.targets] = byTarget(revisions.flatMap(\.targets)) { ($0.package, $0.name) }.map { target in
                JSON([
                    ("package", .text(target.package.underlying)),
                    ("target", .text(target.name.underlying)),
                    ("kind", .init(word: target.kind)),
                    ("path", .text(target.path?.string ?? "")),
                    ("files", .number(Int(clamping: target.files))),
                    ("lines", .number(Int(clamping: target.lines))),
                    ("gates", joined(target.gates)),
                    ("reads", joined(target.reads)),
                ])
            }
            rows[.requirements] = byTarget(revisions.flatMap(\.requirements)) { ($0.package, $0.target) }.map { dependency in
                JSON([
                    ("package", .text(dependency.package.underlying)),
                    ("target", .text(dependency.target.underlying)),
                    ("kind", .init(word: dependency.kind)),
                    ("name", .text(dependency.name)),
                    ("dependency_package", .text(dependency.provider?.underlying ?? "")),
                    ("platforms", joined(dependency.platforms)),
                    ("traits", joined(dependency.traits)),
                ])
            }
            rows[.imports] = byTarget(revisions.flatMap(\.imports)) { ($0.package, $0.target) }.map { imported in
                JSON([
                    ("package", .text(imported.package.underlying)),
                    ("target", .text(imported.target.underlying)),
                    ("module", .text(imported.module)),
                    ("access", .init(word: imported.access)),
                    ("exported", .flag(imported.isExported)),
                    ("attributes", joined(imported.attributes)),
                    ("condition", .text(imported.condition)),
                    ("files", .number(Int(clamping: imported.files))),
                ])
            }
            rows[.types] = byFile(revisions.flatMap(\.declarations)) { ($0.package, $0.target, $0.file) }.enumerated().map { offset, type in
                JSON([
                    ("id", .number(offset + 1)),
                    ("package", .text(type.package.underlying)),
                    ("target", .text(type.target.underlying)),
                    ("path", .text(type.path.description)),
                    ("name", .text(type.path.components.last ?? "")),
                    ("kind", .init(word: type.kind)),
                    ("access", .init(word: type.access)),
                    ("generic_parameters", joined(type.generics)),
                    ("associated_types", joined(type.associated)),
                    ("cases", .number(type.cases.map { Int(clamping: $0) } ?? -1)),
                    ("stored_properties", .number(Int(clamping: type.stored))),
                    ("inherits", joined(type.inherits)),
                    ("aliased", .text(type.aliased)),
                    ("in_extension", .flag(type.isInExtension)),
                    ("frozen", .flag(type.isFrozen)),
                    ("stays_unfrozen", .flag(type.staysUnfrozen)),
                    ("where_clause", .text(type.requirements)),
                    ("module_selector", .text(type.module)),
                    ("condition", .text(type.condition)),
                    ("file", .text(type.file.string)),
                    ("line", .number(Int(clamping: type.line.underlying))),
                    ("last_line", .number(Int(clamping: type.lastLine.underlying))),
                ])
            }
            rows[.extensions] = byTarget(revisions.flatMap(\.extensions)) { ($0.package, $0.target) }.map { declared in
                JSON([
                    ("package", .text(declared.package.underlying)),
                    ("target", .text(declared.target.underlying)),
                    ("extended", .text(declared.extended.description)),
                    ("module_selector", .text(declared.module)),
                    ("conformances", joined(declared.conformances)),
                    ("where_clause", .text(declared.requirements)),
                    ("public_members", .number(Int(clamping: declared.surface))),
                    ("nested_types", .number(Int(clamping: declared.nested))),
                    ("condition", .text(declared.condition)),
                    ("file", .text(declared.file.string)),
                    ("line", .number(Int(clamping: declared.line.underlying))),
                    ("last_line", .number(Int(clamping: declared.lastLine.underlying))),
                ])
            }
            rows[.members] = byFile(revisions.flatMap(\.members)) { ($0.package, $0.target, $0.file) }.map { member in
                var fields: [(Swift.String, Census.Inventory.Field)] = [
                    ("package", .text(member.package.underlying)),
                    ("target", .text(member.target.underlying)),
                    ("owner", .text(member.owner.description)),
                    ("in_extension", .flag(member.isInExtension)),
                    ("kind", .init(word: member.kind)),
                    ("name", .text(member.name)),
                    ("access", .init(word: member.access)),
                    ("static", .flag(member.isStatic)),
                    ("mutating", .flag(member.isMutating)),
                    ("async", .flag(member.isAsync)),
                    ("throws", .text(member.thrown)),
                    ("generic_parameters", joined(member.generics)),
                    ("parameters", .number(member.parameters.count)),
                    ("parameter_types", joined(member.parameters, ", ")),
                    ("parameter_names", joined(member.names)),
                    ("parameter_defaults", joined(member.defaults, "\n")),
                    ("result", .text(member.result)),
                    ("stored", .flag(member.isStored)),
                    ("logic", .flag(member.hasLogic)),
                    ("written_out", .flag(member.isWrittenOut)),
                    ("literal", .flag(member.isLiteral)),
                    ("digest", .text(member.digest.underlying)),
                    ("condition", .text(member.condition)),
                    ("file", .text(member.file.string)),
                    ("line", .number(Int(clamping: member.line.underlying))),
                    ("last_line", .number(Int(clamping: member.lastLine.underlying))),
                ]
                if !member.words.isEmpty { fields.append(("words", joined(member.words, "\n"))) }
                if let isSynthesizable = member.isSynthesizable { fields.append(("synthesizable", .flag(isSynthesizable))) }
                return JSON(fields)
            }
            rows[.locks] = byFile(revisions.flatMap(\.locks)) { ($0.package, $0.target, $0.file) }.map { lock in
                JSON([
                    ("package", .text(lock.package.underlying)),
                    ("target", .text(lock.target.underlying)),
                    ("owner", .text(lock.owner.description)),
                    ("name", .text(lock.name)),
                    ("type", .text(lock.type)),
                    ("reason", .text(lock.reason)),
                    ("file", .text(lock.file.string)),
                    ("line", .number(Int(clamping: lock.line.underlying))),
                ])
            }
            rows[.memberUses] = counted(
                byTarget(revisions.flatMap(\.uses)) { ($0.package, $0.target) }.map { use in
                    ([("package", .text(use.package.underlying)), ("target", .text(use.target.underlying)), ("name", .text(use.name))], use.count)
                }
            )
            rows[.memberCalls] = counted(
                byTarget(revisions.flatMap(\.calls)) { ($0.package, $0.target) }.map { call in
                    (
                        [
                            ("package", .text(call.package.underlying)),
                            ("target", .text(call.target.underlying)),
                            ("from", .text(call.from.description)),
                            ("member", .text(call.member)),
                            ("name", .text(call.name)),
                            ("type", .text(call.type)),
                            ("file", .text(call.file.string)),
                        ], call.count
                    )
                }
            )
            rows[.references] = counted(
                byTarget(revisions.flatMap(\.references)) { ($0.package, $0.target) }.map { reference in
                    (
                        [
                            ("package", .text(reference.package.underlying)),
                            ("target", .text(reference.target.underlying)),
                            ("from", .text(reference.from.description)),
                            ("member", .text(reference.member)),
                            ("written", .text(reference.written.description)),
                            ("position", .init(word: reference.position)),
                            ("generic_parameter", .flag(reference.isGeneric)),
                        ], reference.count
                    )
                }
            )
            rows[.resolvedReferences] = counted(
                reading.resolved.map { resolved in
                    (
                        [
                            ("package", .text(resolved.package.underlying)),
                            ("target", .text(resolved.target.underlying)),
                            ("from", .text(resolved.from.description)),
                            ("member", .text(resolved.member)),
                            ("position", .init(word: resolved.position)),
                            ("type_path", .text(resolved.type.description)),
                            ("type_target", .text(resolved.declaring.target.underlying)),
                            ("type_package", .text(resolved.declaring.package.underlying)),
                            ("ambiguous", .flag(resolved.isAmbiguous)),
                        ], resolved.count
                    )
                }
            )
            rows[.bodies] = byTarget(revisions.flatMap(\.bodies)) { ($0.package, $0.target) }.map { body in
                JSON([
                    ("package", .text(body.package.underlying)),
                    ("target", .text(body.target.underlying)),
                    ("owner", .text(body.owner.description)),
                    ("member", .text(body.member)),
                    ("highest", .text(body.highest?.underlying ?? "")),
                ])
            }
            rows[.parts] = byTarget(revisions.flatMap(\.parts)) { ($0.package, $0.target) }.flatMap { parted in
                parted.parts.map { part in
                    JSON([
                        ("package", .text(parted.package.underlying)),
                        ("target", .text(parted.target.underlying)),
                        ("declarations", joined(part.declarations, "\n")),
                        ("users", joined(part.users)),
                        ("traced", .flag(part.isTraced)),
                    ])
                }
            }
            var spans: [(passage: Census.Passage, digests: [Swift.String])] = []
            for passage in byTarget(revisions.flatMap(\.passages), { ($0.package, $0.target) }) {
                if let last = spans.last?.passage, last.package == passage.package, last.target == passage.target,
                    last.declaration == passage.declaration, last.kind == passage.kind
                {
                    spans[spans.count - 1].digests.append(passage.digest.underlying)
                } else {
                    spans.append((passage, [passage.digest.underlying]))
                }
            }
            rows[.passages] = spans.map { passage, digests in
                JSON([
                    ("package", .text(passage.package.underlying)),
                    ("target", .text(passage.target.underlying)),
                    ("declaration", .text(passage.declaration)),
                    ("kind", .text(passage.kind.rawValue)),
                    ("digests", joined(digests)),
                ])
            }
            rows[.mentions] = byTarget(revisions.flatMap(\.mentions)) { ($0.package, $0.target) }.map { mention in
                JSON([
                    ("package", .text(mention.package.underlying)),
                    ("target", .text(mention.target.underlying)),
                    ("file", .text(mention.file.string)),
                    ("name", .text(mention.name)),
                    ("lines", joined(mention.lines.map { Swift.String($0.underlying) })),
                ])
            }
            rows[.unresolvedReferences] = counted(
                reading.unresolved.map { unresolved in
                    (
                        [
                            ("package", .text(unresolved.package.underlying)),
                            ("target", .text(unresolved.target.underlying)),
                            ("written", .text(unresolved.written.description)),
                        ], unresolved.count
                    )
                }
            )
            rows[.failures] = revisions.flatMap(\.failures).sorted { $0.package.underlying < $1.package.underlying }.map { failure in
                JSON([("package", .text(failure.package.underlying)), ("reason", .text(failure.reason))])
            }
            self.init(rows: rows.mapValues { .read($0) })
        }
    }
#endif
