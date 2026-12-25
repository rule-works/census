#if Refresh && Rules
    import Byte
    import Census
    import Census_Store
    import HTTP_Client
    import IETF_RFC_9110
    import SQLite
    import SQLite_SQL
    import Synchronization
    import Testing
    import Time

    @testable import Census_Refresh

    @Suite(.timeLimit(.minutes(1))) struct `Census.Refresh.index Tests` {
        static let index = """
            <?xml version='1.0' encoding='utf-8'?>
            <rfc-index xmlns="https://www.rfc-editor.org/rfc-index">
              <bcp-entry><doc-id>BCP3</doc-id><is-also><doc-id>RFC1915</doc-id></is-also></bcp-entry>
              <rfc-entry>
                <doc-id>RFC0001</doc-id><title>A &amp; B</title>
                <obsoleted-by><doc-id>RFC0011</doc-id></obsoleted-by>
                <updated-by><doc-id>RFC0012</doc-id><doc-id>RFC0013</doc-id></updated-by>
              </rfc-entry>
              <rfc-entry><doc-id>RFC0011</doc-id><obsoletes><doc-id>RFC0001</doc-id></obsoletes></rfc-entry>
              <rfc-not-issued-entry><doc-id>RFC0014</doc-id></rfc-not-issued-entry>
            </rfc-index>
            """

        static let links: [Census.RFC.Link] = [
            .init(document: .init(1), relation: .replaced, later: .init(11)),
            .init(document: .init(1), relation: .changed, later: .init(12)),
            .init(document: .init(1), relation: .changed, later: .init(13)),
        ]

        static func bytes(_ text: Swift.String) -> [Byte] { text.utf8.map { Byte(bitPattern: $0) } }

        static func failure(reading text: Swift.String) -> Census.Refresh.Failure? {
            do throws(Census.Refresh.Failure) {
                var reader = Census.RFC.Index.Reader()
                try reader.take(bytes(text))
                _ = try reader.index(at: .init(secondsSinceUnixEpoch: 1))
                return nil
            } catch {
                return error
            }
        }

        @Test(arguments: [1, 7, 64, 10_000])
        func `the index is read alike in pieces of any size`(size: Int) throws {
            var reader = Census.RFC.Index.Reader()
            var rest = Self.bytes(Self.index)[...]
            while !rest.isEmpty {
                try reader.take([Byte](rest.prefix(size)))
                rest = rest.dropFirst(size)
            }
            #expect(try reader.index(at: .init(secondsSinceUnixEpoch: 1)) == .init(links: Self.links, at: .init(secondsSinceUnixEpoch: 1)))
        }

        @Test func `an index that is cut off, empty or no index is refused`() {
            #expect(Self.failure(reading: Swift.String(Self.index.dropLast(20))) == .index("it ends before its last entry"))
            #expect(Self.failure(reading: "<html></html>") == .index("it ends before its last entry"))
            #expect(Self.failure(reading: "<rfc-index></rfc-index>") == .index("it names no RFC that a later one replaced or changed"))
            #expect(Self.failure(reading: "<rfc-entry><doc-id>BCP1</doc-id></rfc-entry>") == .index("'BCP1' is no number of an RFC"))
            #expect(Self.failure(reading: "</rfc-entry>") == .index("an entry ends that did not begin"))
        }

        @Test func `the index is read once a day, and on a day it cannot be read the last facts stay and their age is said`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            // SAFETY: the client, the clock and `say` are synchronous closures that may run on any thread, so no actor can stand in.
            let state = Mutex<(seconds: Int64, status: Int, asked: [Swift.String], said: [Swift.String])>((1_800_000_000, 503, [], []))
            let refresh = Census.Refresh(
                database: database,
                source: .init(
                    control: "stack",
                    http: .answered { request in
                        state.withLock { state in
                            state.asked.append(request.target.reference ?? "")
                            return .init(status: .init(state.status), headers: [], content: Self.bytes(Self.index))
                        }
                    },
                    token: "invented"
                ),
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: state.withLock { $0.seconds }) },
                say: { line in state.withLock { $0.said.append(line) } }
            )
            func next(after seconds: Int64 = 0, answering status: Int) async {
                state.withLock { $0 = ($0.seconds + seconds, status, [], []) }
                await refresh.documents()
            }
            await next(answering: 503)
            #expect(try await store.indexed() == nil)
            #expect(state.withLock { $0.said } == [#"census: the RFC Editor's index could not be read (index("the RFC Editor answered 503")); none are held"#])
            await next(answering: 200)
            let read = Time.Instant(secondsSinceUnixEpoch: 1_800_000_000)
            #expect(try await store.indexed() == read)
            #expect(state.withLock { $0.asked } == ["https://www.rfc-editor.org/rfc-index.xml"])
            await next(after: 3_600, answering: 200)
            #expect(state.withLock { $0.asked } == [])
            await next(after: 172_800, answering: 503)
            #expect(try await store.indexed() == read)
            #expect(state.withLock { $0.said } == [#"census: the RFC Editor's index could not be read (index("the RFC Editor answered 503")); the facts held are 2 days old"#])
            await next(after: 60, answering: 200)
            #expect(try await store.indexed() == .init(secondsSinceUnixEpoch: 1_800_176_460))
            #expect(state.withLock { $0.said } == ["census: the RFC Editor's index names 3 later documents, as held"])
        }
    }
#endif
