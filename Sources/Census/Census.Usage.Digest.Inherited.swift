import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Digest {

    struct Inherited: Hashable, Sendable {
        let owner: Owner
        let type: Census.Usage.Symbol
    }
}
