import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Judge {

    struct Reach {
        let package: Census.Usage.Symbol
        var others: Set<Census.Usage.Symbol> = []
        var isOwn = false
        var isSettled: Bool { isOwn || others.count > 1 }
        var only: Census.Usage.Symbol? { !isOwn && others.count == 1 ? others.first : nil }
        var isNone: Bool { !isOwn && others.isEmpty }
    }
}
