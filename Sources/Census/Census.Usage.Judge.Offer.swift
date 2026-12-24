import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Judge {

    struct Offer {
        var bases: Set<Census.Usage.Symbol> = []
        var paths: Set<Census.Usage.Symbol> = []
        var isKept = false
    }
}
