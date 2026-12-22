import Package
import Tagged

extension Census.Burden.Graph {
    struct Taking: Hashable {
        let traits: [Swift.String]
        let dependencies: Swift.Set<Swift.Int>
    }
}
