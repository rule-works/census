import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Index {

    struct Owner: Hashable {
        let package: Census.Package.ID
        let path: String
    }
}
