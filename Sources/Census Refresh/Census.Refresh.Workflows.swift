#if Refresh
    public import Census
    public import Git
    import GitHub_API
    public import GitHub_API_Identity

    extension Census.Refresh {
        public struct Workflows: Swift.Sendable {
            public let keys: GitHub.API.Workflow.Identity.Keys
            public let audience: Swift.String
            public let files: Swift.Set<Git.Path>

            public init(keys: GitHub.API.Workflow.Identity.Keys, audience: Swift.String, files: Swift.Set<Git.Path> = Self.senders) {
                self.keys = keys
                self.audience = audience
                self.files = files
            }
        }
    }

    extension Census.Refresh.Workflows {
        public static var senders: Swift.Set<Git.Path> {
            let names = ["census", "census-requests", "harness", "sweep", "sweep-daily", "sweep-post"]
            return Swift.Set(names.compactMap { Git.Path(rawValue: ".github/workflows/\($0).yml") })
        }

        static let main = "refs/heads/main"

        func admits(_ token: Swift.String, from repository: GitHub.API.Repository.Slug) async throws(Census.Refresh.Failure) -> Swift.Bool {
            let identity: GitHub.API.Workflow.Identity
            do throws(GitHub.API.Workflow.Identity.Failure) {
                identity = try await keys.identity(of: token, audience: audience)
            } catch {
                guard case .keys = error else { return false }
                throw .keys
            }
            return identity.repository == repository && identity.ref.description == Self.main
                && identity.workflow.repository == repository && identity.workflow.ref.description == Self.main
                && files.contains(identity.workflow.path)
        }
    }
#endif
