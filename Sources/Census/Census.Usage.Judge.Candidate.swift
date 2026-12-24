import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Judge {

    struct Candidate: Sendable {
        let target: Census.Usage.Unit
        let owner: Census.Usage.Symbol
        let name: Census.Usage.Symbol
    }
}
