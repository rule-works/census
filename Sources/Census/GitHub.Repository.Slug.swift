public import GitHub_API
import Tagged

extension GitHub.Repository.Slug {
    public init?(_ dependency: Census.Dependency) {
        guard dependency.kind == .url else { return nil }
        self.init(remote: dependency.location)
    }
}
