#if Refresh
    import Byte
    import Census
    import Census_Store
    import HTTP
    import HTTP_Client
    import IETF_RFC_3986
    import IETF_RFC_9110
    import ISO_9075_3
    import Time

    extension Census.Refresh {
        static var index: Swift.String { "https://www.rfc-editor.org/rfc-index.xml" }

        static var day: Swift.Int { 86_400 }

        static var fresh: Swift.Int { 82_800 }

        func documents() async {
            let held: Time.Instant?
            do throws(ISO.`9075`.`3`.Error) {
                held = try await Self.indexed(on: database)
            } catch {
                say("census: the date of the RFC Editor's index held could not be read: \(error)")
                return
            }
            if let held, Self.age(of: held, at: now()) < Self.fresh { return }
            do throws(Failure) {
                let index = try await Self.index(over: source.http, at: now())
                let isNew = try await Self.record(index, on: database)
                say("census: the RFC Editor's index names \(index.links.count) later documents, \(isNew ? "not all as held" : "as held")")
                if isNew { stores += 1 }
            } catch {
                let kept = held.map { "the facts held are \(Self.age(of: $0, at: now()) / Self.day) days old" } ?? "none are held"
                say("census: the RFC Editor's index could not be read (\(error)); \(kept)")
            }
        }

        static func age(of held: Time.Instant, at now: Time.Instant) -> Swift.Int {
            Swift.Int(now.seconds - held.seconds)
        }

        @concurrent
        static func index(over http: HTTP.Client, at: Time.Instant) async throws(Failure) -> Census.RFC.Index {
            let answer: IETF.RFC.`9110`.Message.Response<HTTP.Client.Body>
            let request = try Self.asking()
            do throws(HTTP.Client.Error) {
                answer = try await http.stream(request)
            } catch {
                throw .index("the RFC Editor could not be reached")
            }
            guard answer.status.isSuccessful else { throw .index("the RFC Editor answered \(answer.status.code)") }
            var reader = Census.RFC.Index.Reader()
            var chunks = answer.content?.makeAsyncIterator()
            while let chunk = try await Self.next(&chunks) { try reader.take(chunk) }
            return try reader.index(at: at)
        }

        static func next(_ chunks: inout HTTP.Client.Reader?) async throws(Failure) -> [Byte]? {
            do throws(HTTP.Client.Error) {
                return try await chunks?.next(isolation: #isolation)
            } catch {
                throw .index("the answer of the RFC Editor broke off")
            }
        }

        static func asking() throws(Failure) -> IETF.RFC.`9110`.Message.Request<[Byte]> {
            do {
                let agent = IETF.RFC.`9110`.Field(name: .init(unchecked: "User-Agent"), value: try .init("census"))
                return .init(method: .get, target: .resource(try .init(index)), headers: .init([agent]))
            } catch {
                throw .index("the request could not be written")
            }
        }

        static func indexed<Database: ISO.`9075`.`3`.Database>(on database: Database) async throws(ISO.`9075`.`3`.Error) -> Time.Instant? {
            try await Census.Store(database).indexed()
        }

        static func record<Database: ISO.`9075`.`3`.Database>(_ index: Census.RFC.Index, on database: Database) async throws(Failure) -> Swift.Bool {
            do throws(ISO.`9075`.`3`.Error) {
                return try await Census.Store(database).record(index)
            } catch {
                throw .database("\(error)")
            }
        }
    }
#endif
