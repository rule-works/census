#if Inventory
    public import Cardinal
    public import Census
    import JSON

    extension Census.Inventory.Document {
        public enum Cut: Hashable, Sendable {
            case piece(Swift.Int)
            case rest(pieces: Swift.Int)
        }

        static let severable: [Census.Inventory.Table] = [.memberUses, .memberCalls, .references, .resolvedReferences, .mentions]

        public static func documents(of document: Self, holding bound: Cardinal = Cardinal(32 << 20 as Swift.UInt)) -> [Self] {
            let bound = Swift.Int(clamping: bound)
            let held = document.tables.rows.compactMapValues { if case .read(let rows) = $0 { rows } else { nil } }
            guard document.cut == nil, held[.repositories]?.count == 1, bytes(of: document).count > bound else { return [document] }
            var pieces: [[Census.Inventory.Table: [JSON]]] = []
            var piece: [Census.Inventory.Table: [JSON]] = [:]
            var size = 0
            var rest = held
            for table in severable {
                for row in rest.removeValue(forKey: table) ?? [] {
                    let more = row.serialize(as: [Swift.UInt8].self).count + 1
                    if size > 0, size + more > bound {
                        pieces.append(piece)
                        piece = [:]
                        size = 0
                    }
                    piece[table, default: []].append(row)
                    size += more
                }
            }
            if !piece.isEmpty { pieces.append(piece) }
            guard !pieces.isEmpty else { return [document] }
            func part(_ cut: Cut, _ rows: [Census.Inventory.Table: [JSON]]) -> Self {
                .init(reader: document.reader, reading: document.reading, apart: document.apart, cut: cut, tables: .init(rows: rows.mapValues { .read($0) }))
            }
            let named = held.filter { $0.key == .repositories || $0.key == .packages }
            return pieces.enumerated().map { offset, rows in part(.piece(offset + 1), rows.merging(named) { piece, _ in piece }) }
                + [part(.rest(pieces: pieces.count), rest)]
        }
    }
#endif
