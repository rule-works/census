#if Refresh
    public import Census
    public import GitHub_API_Identity

    extension Census.Refresh {
        public struct Workflows: Swift.Sendable {
            public let keys: GitHub.API.Workflow.Identity.Keys
            public let audience: Swift.String
            public let senders: [Sender]

            public init(keys: GitHub.API.Workflow.Identity.Keys, audience: Swift.String, senders: [Sender]) {
                self.keys = keys
                self.audience = audience
                self.senders = senders
            }
        }
    }

    extension Census.Refresh.Workflows {
        func admits(_ token: Swift.String, on route: Census.Refresh.Hook.Route) async throws(Census.Refresh.Failure) -> Swift.Bool {
            let identity: GitHub.API.Workflow.Identity
            do throws(GitHub.API.Workflow.Identity.Failure) {
                identity = try await keys.identity(of: token, audience: audience)
            } catch {
                guard case .keys = error else { return false }
                throw .keys
            }
            return senders.contains { $0.admits(identity, on: route) }
        }
    }
#endif
