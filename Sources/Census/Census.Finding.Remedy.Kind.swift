public import JSON

extension Census.Finding.Remedy {
    public enum Kind: String, CaseIterable, Hashable, Sendable {
        case call
        case open
        case drop
        case declare
        case nothing = "none"
    }
}

extension Census.Finding.Remedy.Kind {
    public var phrase: String {
        switch self {
        case .call: "call the lower one"
        case .open: "open the lower one"
        case .drop: "drop the whole package"
        case .declare: "delete it and declare the conformance"
        case .nothing: "no action computed"
        }
    }
}

extension Census.Finding.Remedy.Kind: LosslessStringConvertible {
    public init?(_ description: String) {
        self.init(rawValue: description)
    }

    public var description: String { rawValue }
}

extension Census.Finding.Remedy.Kind: JSON.Coded {}
