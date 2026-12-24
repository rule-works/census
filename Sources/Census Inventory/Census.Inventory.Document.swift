#if Inventory
    public import Cardinal
    import Product_Macro
    public import Tagged
    public import Census
    import JSON

    extension Census.Inventory {
        @Memberwise
        public struct Document: Sendable {
            public let reader: Census.Revision.Facts.Version
            @Default(nil) public let reading: Swift.String?
            @Default(false) public let apart: Swift.Bool
            @Default(nil) public let cut: Cut?
            public let tables: Tables
        }
    }

    extension Census.Inventory.Document {
        static let version = "reader"

        static let part = "reading"

        static let beside = "apart"

        static let severed = "cut"

        static let piece = "piece"

        static let pieces = "pieces"

        public init(_ reading: Census.Run.Reading) {
            self.init(reader: Census.Revision.Facts.version, reading: reading.name, apart: reading.apart, tables: .init(reading))
        }

        public init(parsing bytes: [Swift.UInt8]) throws(Census.Inventory.Error) {
            let document: JSON
            do throws(JSON.Error) {
                document = try JSON.parse(Swift.String(decoding: bytes, as: Swift.UTF8.self))
            } catch {
                throw .document("\(error)")
            }
            guard document.isObject else { throw .document("not an object") }
            let severed = document[Self.severed]
            guard let reader = Swift.Int(severed.isNull ? document[Self.version] : severed) else { throw .document("no reader version") }
            let cut: Cut?
            if severed.isNull {
                cut = nil
            } else if let number = Swift.Int(document[Self.piece]), number > 0 {
                cut = .piece(number)
            } else if let count = Swift.Int(document[Self.pieces]), count > 0 {
                cut = .rest(pieces: count)
            } else {
                throw .document("a cut document states neither which piece it is nor how many went before it")
            }
            let named = document[Self.part]
            let reading: Swift.String? = named.isNull ? nil : Swift.String(named)
            guard reading?.isEmpty != true else { throw .document("the reading is named by an empty string, or not by a string") }
            let beside = document[Self.beside]
            let apart: Swift.Bool? = beside.isNull ? false : Swift.Bool(beside)
            guard let apart else { throw .document("apart is neither true nor false") }
            var rows: [Census.Inventory.Table: [JSON]] = [:]
            for table in Census.Inventory.Table.allCases {
                let member = document[table.rawValue]
                if member.isNull { continue }
                rows[table] = try Census.Inventory.Tables.rows(of: member, in: table)
            }
            self.init(reader: .init(reader), reading: reading, apart: apart, cut: cut, tables: .init(rows: rows))
        }

        public static func bytes(of document: Self) -> [Swift.UInt8] {
            var bytes = Swift.Array("{\"\(document.cut == nil ? version : severed)\":\(document.reader.underlying)".utf8)
            switch document.cut {
            case .piece(let number): bytes.append(contentsOf: Swift.Array(",\n\"\(piece)\":\(number)".utf8))
            case .rest(let count): bytes.append(contentsOf: Swift.Array(",\n\"\(pieces)\":\(count)".utf8))
            case nil: break
            }
            if let reading = document.reading {
                bytes.append(contentsOf: Swift.Array(",\n\"\(part)\":".utf8))
                bytes.append(contentsOf: JSON.string(reading).serialize(as: [Swift.UInt8].self))
            }
            if document.apart { bytes.append(contentsOf: Swift.Array(",\n\"\(beside)\":true".utf8)) }
            for table in Census.Inventory.Table.allCases {
                bytes.append(contentsOf: Swift.Array(",\n\"\(table.rawValue)\":".utf8))
                bytes.append(contentsOf: JSON.array(document.tables.rows[table] ?? []).serialize(as: [Swift.UInt8].self))
            }
            bytes.append(contentsOf: Swift.Array("\n}\n".utf8))
            return bytes
        }
    }

    extension Census.Run.Reading {
        public static func parts(of reading: Self, holding count: Cardinal, facts limit: Cardinal = 60_000) -> [Self] {
            let size = Swift.max(Swift.Int(clamping: count), 1)
            var resolved: [Census.Package.ID: [Census.Reference.Resolved]] = [:]
            for reference in reading.resolved { resolved[reference.package, default: []].append(reference) }
            var parts: [[Census.Revision.Facts]] = []
            var held = 0
            for facts in reading.revisions {
                let weight =
                    facts.declarations.count + facts.members.count + facts.extensions.count + facts.uses.count + facts.calls.count
                    + facts.references.count + facts.mentions.count + facts.packages.reduce(0) { $0 + (resolved[$1.id]?.count ?? 0) }
                if let last = parts.last, last.count < size, held + weight <= Swift.Int(clamping: limit) {
                    parts[parts.count - 1].append(facts)
                    held += weight
                } else {
                    parts.append([facts])
                    held = weight
                }
            }
            return parts.map { revisions in
                Self(
                    name: reading.name,
                    at: reading.at,
                    revisions: revisions,
                    resolved: revisions.flatMap(\.packages).flatMap { resolved[$0.id] ?? [] },
                    apart: reading.apart
                )
            }
        }
    }
#endif
