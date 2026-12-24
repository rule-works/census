import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Judge {
    struct Pair: Sendable {
        let declaring: Census.Usage.Unit
        let user: Census.Usage.Unit
    }
}
