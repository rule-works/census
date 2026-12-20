public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census.Thinning.Import {
    @Coded
    public struct Repeated: Hashable, Sendable {
        public let module: String
        public let kind: Kind
        public let depth: Cardinal?
        public let repositories: [Census.Repository.ID]
        public let targets: Cardinal
        public let files: Cardinal

        public init(
            module: String,
            kind: Kind,
            depth: Cardinal?,
            repositories: [Census.Repository.ID],
            targets: Cardinal,
            files: Cardinal
        ) {
            self.module = module
            self.kind = kind
            self.depth = depth
            self.repositories = repositories
            self.targets = targets
            self.files = files
        }
    }
}

extension Census.Thinning.Import.Repeated: JSON.Coded {}
