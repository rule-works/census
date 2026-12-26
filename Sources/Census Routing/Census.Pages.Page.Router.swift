#if IETF_RFC_9110
    public import Census
    public import Coder
    import Dependency
    public import HTTP
    public import HTTP_Router
    import HTTP_Router_Dependency
    import HTTP_Router_Interface
    public import IETF_RFC_9110
    import Parser
    import Serializer

    extension Census.Pages.Page {
        public struct Router: Swift.Sendable {
            public init() {}
        }
    }

    extension Census.Pages.Page.Router: Parsing, Serializing, Coding {
        public typealias Input = HTTP.Router.Request
        public typealias Output = Census.Pages.Page
        public typealias Buffer = HTTP.Router.Request
        public typealias Failure = HTTP.Router.Error
        public typealias Body = Never

        public borrowing func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Census.Pages.Page {
            let reference = input.target.reference ?? ""
            let split = reference.firstIndex(of: "?") ?? reference.endIndex
            var path = Swift.String(reference[..<split])
            guard !path.hasSuffix(".json") else { throw .mismatch }
            if path.count > 1, path.hasSuffix("/") { path.removeLast() }
            var copy = input
            copy.target = .init(unchecked: path + ".json" + reference[split...])
            let call = try Census.Pages.router.parse(&copy)
            var shown = Census.Pages.Page.Shown()
            if case .catalogue = call {
                shown = try Census.Pages.Page.Shown.Fields().parse(&copy)
            }
            guard let page = Census.Pages.Page(call, shown: shown) else { throw .mismatch }
            input = copy
            return page
        }

        public borrowing func serialize(
            _ output: borrowing Census.Pages.Page,
            into buffer: inout HTTP.Router.Request
        ) throws(HTTP.Router.Error) {
            let page = copy output
            try Census.Pages.router.serialize(page.call, into: &buffer)
            if case .catalogue(_, _, let shown) = page {
                try Census.Pages.Page.Shown.Fields().serialize(shown, into: &buffer)
            }
            let reference = buffer.target.reference ?? ""
            let split = reference.firstIndex(of: "?") ?? reference.endIndex
            let path = reference[..<split]
            guard path.hasSuffix(".json") else { throw .unprintable }
            buffer.target = .init(unchecked: Swift.String(path.dropLast(5)) + reference[split...])
        }
    }

    extension Census.Pages.Page: HTTP.Routable {
        public static var router: Router {
            return Router()
        }
    }

    extension Census.Pages.Page {
        public var address: Swift.String {
            @Dependency(Self.self) var router
            do throws(HTTP.Router.Error) {
                return try router.target(for: self).reference ?? "/repositories"
            } catch {
                return "/repositories"
            }
        }
    }
#endif
