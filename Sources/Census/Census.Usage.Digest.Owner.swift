import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Digest {

    struct Owner: Hashable, Sendable {
        let package: Census.Usage.Symbol
        let path: Census.Usage.Symbol
    }
}
