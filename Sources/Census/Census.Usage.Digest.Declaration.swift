import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Digest {
    struct Declaration: Sendable {
        let target: Census.Usage.Unit
        let path: Census.Usage.Symbol
        let enclosing: Census.Usage.Symbol
        let last: Census.Usage.Symbol?
        let depth: UInt32
        let kind: Census.Declaration.Kind
        let access: Census.Access
        let file: Census.Usage.Symbol
        let line: UInt32
    }
}
