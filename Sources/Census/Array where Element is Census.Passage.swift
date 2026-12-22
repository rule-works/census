import Package
import Package_Manager_Model
import Tagged

extension Array where Element == Census.Passage {
    public init(untested facts: Census.Revision.Facts) {
        let tests = Set(facts.targets.filter { $0.kind == .test }.map { Census.Revision.Exposed(package: $0.package, target: $0.name) })
        var seen: Set<Census.Passage> = []
        self = facts.passages.filter { !tests.contains(.init(package: $0.package, target: $0.target)) && seen.insert($0).inserted }
    }
}
