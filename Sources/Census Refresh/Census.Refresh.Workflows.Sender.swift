#if Refresh
    public import Census
    public import Git
    public import GitHub_API
    import GitHub_API_Identity

    extension Census.Refresh.Workflows {
        public struct Sender: Swift.Hashable, Swift.Sendable {
            public let repository: GitHub.API.Repository.Slug
            public let files: Swift.Set<Git.Path>
            public let branch: Git.Branch
            public let kinds: Swift.Set<Census.Refresh.Hook.Route>

            public init(
                repository: GitHub.API.Repository.Slug,
                files: Swift.Set<Git.Path>,
                branch: Git.Branch,
                kinds: Swift.Set<Census.Refresh.Hook.Route>
            ) {
                self.repository = repository
                self.files = files
                self.branch = branch
                self.kinds = kinds
            }
        }
    }

    extension Census.Refresh.Workflows.Sender {
        public static func fleet(of control: GitHub.API.Owner.Login) -> Self {
            let names = ["census", "census-requests", "harness", "sweep", "sweep-daily", "sweep-post"]
            return .init(
                repository: .init(owner: control, name: ".github"),
                files: Swift.Set(names.compactMap { Git.Path(rawValue: ".github/workflows/\($0).yml") }),
                branch: "main",
                kinds: Swift.Set(Census.Refresh.Hook.Route.allCases).subtracting([.replays])
            )
        }

        func admits(_ identity: GitHub.API.Workflow.Identity, on route: Census.Refresh.Hook.Route) -> Swift.Bool {
            let ref = "refs/heads/\(branch)"
            return kinds.contains(route)
                && identity.repository == repository && identity.ref.description == ref
                && identity.workflow.repository == repository && identity.workflow.ref.description == ref
                && files.contains(identity.workflow.path)
        }
    }
#endif
