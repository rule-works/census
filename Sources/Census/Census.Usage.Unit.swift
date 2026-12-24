import Package
import Tagged

extension Census.Usage {

    struct Unit: Hashable, Sendable {
        let package: Symbol
        let target: Symbol
    }
}
