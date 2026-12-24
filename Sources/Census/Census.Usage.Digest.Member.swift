import Package
import Package_Manager_Model
import Tagged

extension Census.Usage.Digest {

    struct Member: Sendable {
        let target: Census.Usage.Unit
        let owner: Census.Usage.Symbol
        let last: Census.Usage.Symbol?
        let name: Census.Usage.Symbol
        let base: Census.Usage.Symbol
        let chain: Census.Usage.Symbol?
        let passed: Census.Usage.Symbol?
        let file: Census.Usage.Symbol
        let line: UInt32
        let kind: Census.Member.Kind
        let access: Census.Access
        let isImplicit: Bool
        let isOperator: Bool
    }
}
