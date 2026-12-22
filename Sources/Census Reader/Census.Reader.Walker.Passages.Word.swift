#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Walker.Passages {
        enum Word: Swift.Hashable {
            case name(Swift.String)
            case text(Swift.String)
        }
    }
#endif
