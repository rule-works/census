import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Index {
    struct Writer: Hashable {
        let target: Census.Revision.Exposed
        let from: String
    }
}
