import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Digest {

    struct Typed: Hashable, Sendable {
        let unit: UInt32
        let declaring: Census.Usage.Unit
        let path: Census.Usage.Symbol
    }
}
