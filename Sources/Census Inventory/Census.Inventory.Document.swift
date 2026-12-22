#if Inventory
    public import Cardinal
    public import Tagged
    public import Census
    import JSON

    extension Census.Inventory {
        public struct Document: Sendable {
            public let reader: Census.Revision.Facts.Version
            public let reading: Swift.String?
            public let apart: Swift.Bool
            public let tables: Tables

            public init(reader: Census.Revision.Facts.Version, reading: Swift.String? = nil, apart: Swift.Bool = false, tables: Tables) {
                self.reader = reader
                self.reading = reading
                self.apart = apart
                self.tables = tables
            }
        }
    }

    extension Census.Inventory.Document {
        static let version = "reader"

        static let part = "reading"

        static let beside = "apart"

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
            guard let reader = Swift.Int(document[Self.version]) else { throw .document("no reader version") }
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
            self.init(reader: .init(reader), reading: reading, apart: apart, tables: .init(rows: rows))
        }

        public static func bytes(of document: Self) -> [Swift.UInt8] {
            var bytes = Swift.Array("{\"\(version)\":\(document.reader.underlying)".utf8)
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
        public static func parts(of reading: Self, holding count: Cardinal) -> [Self] {
            let size = Swift.max(Swift.Int(clamping: count), 1)
            return Swift.stride(from: 0, to: reading.revisions.count, by: size).map { start in
                Self(
                    name: reading.name,
                    at: reading.at,
                    revisions: reading.revisions[start..<Swift.min(start + size, reading.revisions.count)].map(Census.Revision.Facts.stored(of:)),
                    apart: reading.apart
                )
            }
        }
    }
#endif
