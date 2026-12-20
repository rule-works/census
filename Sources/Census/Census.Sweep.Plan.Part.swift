public import JSON
import JSON_Macros
import JSON_Tagged

extension Census.Sweep.Plan {
    @Coded
    public struct Part: Hashable, Sendable {
        public let id: String
        public let repositories: [Census.Repository.ID]

        public init(id: String, repositories: [Census.Repository.ID]) {
            self.id = id
            self.repositories = repositories
        }
    }
}

extension Census.Sweep.Plan.Part: JSON.Coded {}
