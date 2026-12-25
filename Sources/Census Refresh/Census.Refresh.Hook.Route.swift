#if Refresh
    public import Census
    import Dependency
    import HTTP
    import HTTP_Router
    import HTTP_Router_Dependency
    public import IETF_RFC_9110
    public import Optic_Case_Macro

    extension Census.Refresh.Hook {
        @Prisms
        public enum Route: Swift.Hashable, Swift.Sendable, Swift.CaseIterable {
            case readings
            case sweeps
            case plans
            case harnesses
            case placements
            case interfaces
            case coverages
            case conformances
            case unused
            case tests
            case growth
            case requests
            case speeds
            case replays
        }
    }

    extension Census.Refresh.Hook.Route {
        public init?<Content>(_ request: IETF.RFC.`9110`.Message.Request<Content>) {
            self.init(target: request.target)
        }

        var isSigned: Swift.Bool { self == .replays || self == .placements }

        init?(target: HTTP.Target) {
            @Dependency(Self.self) var router
            do throws(HTTP.Router.Error) {
                self = try router.call(for: HTTP.Router.Request(method: .post, target: target))
            } catch {
                return nil
            }
        }

        public var target: IETF.RFC.`9110`.Target? {
            @Dependency(Self.self) var router
            do throws(HTTP.Router.Error) {
                return try router.target(for: self)
            } catch {
                return nil
            }
        }
    }
#endif
