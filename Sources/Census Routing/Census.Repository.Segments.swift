#if IETF_RFC_9110
    public import Census
    public import Coder
    public import HTTP
    public import HTTP_Router
    import Product_Macro
    import Tagged

    extension Census.Repository {
        @Memberwise
        public struct Segments: Swift.Sendable {
            @Default("") public let ending: Swift.String
        }
    }

    extension Census.Repository.Segments: Coding {
        public typealias Input = HTTP.Router.Request
        public typealias Output = Census.Repository.ID
        public typealias Buffer = HTTP.Router.Request
        public typealias Failure = HTTP.Router.Error

        @Coder.Builder<HTTP.Router.Request, HTTP.Router.Request>
        public var body: some HTTP.Router.`Protocol`<Census.Repository.ID> {
            Self.parts(ending).map(
                to: { parts throws(HTTP.Router.Error) in
                    guard !parts.first.isEmpty, !parts.second.isEmpty else { throw .mismatch }
                    return Census.Repository.ID("\(parts.first)/\(parts.second)")
                },
                from: { repository throws(HTTP.Router.Error) in
                    let parts = repository.underlying.split(separator: "/", omittingEmptySubsequences: false)
                    guard parts.count == 2 else { throw .unprintable }
                    return Pair(Swift.String(parts[0]), Swift.String(parts[1]))
                }
            )
        }

        @Coder.Builder<HTTP.Router.Request, HTTP.Router.Request>
        static func parts(_ ending: Swift.String) -> some HTTP.Router.`Protocol`<Pair<Swift.String, Swift.String>> {
            HTTP.Segment.Value<Swift.String>()
            HTTP.Segment.Value<Swift.String>(ending: ending)
        }
    }
#endif
