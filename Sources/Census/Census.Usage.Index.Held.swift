import Product_Macro
import Tagged

extension Census.Usage.Index {

    struct Held: Sendable {
        let revision: Revision
        let digest: Census.Usage.Digest
    }
}
