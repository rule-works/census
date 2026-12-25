#if Refresh
    import Byte
    import Census
    import Time
    import XML

    extension Census.RFC.Index {
        struct Reader: Swift.Sendable {
            var links: [Census.RFC.Link] = []
            var entries = 0
            var closed = false
            var rest: [Swift.UInt8] = []
        }
    }

    extension Census.RFC.Index.Reader {
        static let opening = [Swift.UInt8]("<rfc-entry>".utf8)
        static let closing = [Swift.UInt8]("</rfc-entry>".utf8)
        static let end = [Swift.UInt8]("</rfc-index>".utf8)

        mutating func take(_ chunk: [Byte]) throws(Census.Refresh.Failure) {
            var search = Swift.max(0, rest.count - Self.closing.count)
            rest += chunk.lazy.map(\.bitPattern)
            var start = 0
            while let closing = rest[search...].firstRange(of: Self.closing) {
                guard let opening = rest[start..<closing.lowerBound].firstRange(of: Self.opening) else {
                    throw .index("an entry ends that did not begin")
                }
                try read(rest[opening.lowerBound..<closing.upperBound])
                start = closing.upperBound
                search = start
            }
            closed = closed || rest[search...].firstRange(of: Self.end) != nil
            rest.removeFirst(start)
        }

        mutating func read(_ entry: Swift.ArraySlice<Swift.UInt8>) throws(Census.Refresh.Failure) {
            let root: XML
            do throws(XML.Error) {
                root = try XML.parse([Swift.UInt8](entry)).root
            } catch {
                throw .index("an entry is no XML: \(error)")
            }
            let document = try Self.document(root["doc-id"])
            entries += 1
            for (name, relation) in [("obsoleted-by", Census.RFC.Relation.replaced), ("updated-by", .changed)] {
                for later in root[name].children.named["doc-id"] {
                    links.append(.init(document: document, relation: relation, later: try Self.document(later)))
                }
            }
        }

        static func document(_ element: XML) throws(Census.Refresh.Failure) -> Census.RFC {
            let text = element.text()
            guard let document = Census.RFC(rawValue: text) else { throw .index("'\(text)' is no number of an RFC") }
            return document
        }

        func index(at: Time.Instant) throws(Census.Refresh.Failure) -> Census.RFC.Index {
            guard closed else { throw .index("it ends before its last entry") }
            guard entries > 0, !links.isEmpty else { throw .index("it names no RFC that a later one replaced or changed") }
            return .init(links: links, at: at)
        }
    }
#endif
