#if Inventory
    public import Byte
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

        public init(parsing bytes: [Byte]) throws(Census.Inventory.Error) {
            let members: [(Swift.String, JSON)]
            let ranges: [Census.Inventory.Table: Swift.Range<Int>]
            do throws(JSON.Error) {
                (members, ranges) = try Self.members(of: bytes.span)
            } catch {
                throw .document("\(error)")
            }
            let document = JSON.object(members)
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
            for table in Census.Inventory.Table.allCases where !document[table.rawValue].isNull {
                throw .malformed(table, "not an array")
            }
            self.init(reader: .init(reader), reading: reading, apart: apart, cut: cut, tables: .init(rows: ranges.mapValues { .written(bytes, $0) }))
        }

        static func members(
            of bytes: borrowing Swift.Span<Byte>
        ) throws(JSON.Error) -> (stated: [(Swift.String, JSON)], ranges: [Census.Inventory.Table: Swift.Range<Int>]) {
            var stated: [(Swift.String, JSON)] = []
            var ranges: [Census.Inventory.Table: Swift.Range<Int>] = [:]
            var events = JSON.Span.Stream(bytes)
            while let key = try events.key(stated.count + ranges.count) {
                if let table = Census.Inventory.Table(rawValue: key), events.peek() == UInt8(ascii: "[") {
                    let start = Int(bitPattern: events.offset)
                    try events.skip()
                    ranges[table] = start..<Int(bitPattern: events.offset)
                } else {
                    stated.append((key, try JSON(events: &events)))
                }
            }
            if let token = try events.next() {
                throw .invalidSyntax(message: "\(token.description) after the document", location: events.position().location)
            }
            return (stated, ranges)
        }

        public static func bytes(of document: Self) -> [Byte] {
            var bytes = [Byte](utf8: "{\"\(document.cut == nil ? version : severed)\":\(document.reader.underlying)")
            switch document.cut {
            case .piece(let number): bytes.append(contentsOf: [Byte](utf8: ",\n\"\(piece)\":\(number)"))
            case .rest(let count): bytes.append(contentsOf: [Byte](utf8: ",\n\"\(pieces)\":\(count)"))
            case nil: break
            }
            if let reading = document.reading { bytes.append(contentsOf: [Byte](utf8: ",\n\"\(part)\":\(JSON.string(reading).serialize())")) }
            if document.apart { bytes.append(contentsOf: [Byte](utf8: ",\n\"\(beside)\":true")) }
            for table in Census.Inventory.Table.allCases {
                bytes.append(contentsOf: [Byte](utf8: ",\n\"\(table.rawValue)\":"))
                bytes.append(contentsOf: document.tables.bytes(of: table).lazy.map { Byte(bitPattern: $0) })
            }
            bytes.append(contentsOf: [Byte](utf8: "\n}\n"))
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
