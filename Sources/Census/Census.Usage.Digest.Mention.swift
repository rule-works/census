import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Digest {

    struct Mention: Hashable, Sendable {
        let unit: UInt32
        let path: Census.Usage.Symbol
        let isOutside: Bool
    }
}
