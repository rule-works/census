#if Inventory
    public import Byte
    public import Census
    public import JSON

    extension Census.Inventory.Tables {
        @usableFromInline
        enum Rows: Sendable {
            case read([JSON])
            case written([Byte], Swift.Range<Int>)
        }
    }

    extension Census.Inventory.Tables {
        static func each(
            _ table: Census.Inventory.Table,
            of tables: Self,
            _ body: (Census.Inventory.Row) throws(Census.Inventory.Error) -> Void
        ) throws(Census.Inventory.Error) {
            switch tables.rows[table] {
            case nil: return

            case .read(let rows):
                for (index, json) in rows.enumerated() { try body(.init(table: table, index: index, json: json)) }

            case .written(let bytes, let range): try Self.each(table, in: bytes.span.extracting(range), body)
            }
        }

        static func each(
            _ table: Census.Inventory.Table,
            in bytes: borrowing Swift.Span<Byte>,
            _ body: (Census.Inventory.Row) throws(Census.Inventory.Error) -> Void
        ) throws(Census.Inventory.Error) {
            var events = JSON.Span.Stream(bytes)
            var index = 0
            while let json = try Self.row(index, of: table, in: &events) {
                try body(.init(table: table, index: index, json: json))
                index += 1
            }
        }

        @_lifetime(events: copy events)
        static func row(_ index: Int, of table: Census.Inventory.Table, in events: inout JSON.Span.Stream) throws(Census.Inventory.Error) -> JSON? {
            do throws(JSON.Error) {
                return try events.element(index) ? .some(try JSON(events: &events)) : .none
            } catch {
                throw .malformed(table, "\(error)")
            }
        }
    }
#endif
