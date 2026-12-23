public import JSON
extension Census.Repository {
    public enum Class: String, CaseIterable, Hashable, Sendable {
        case atom
        case standard
        case composition
        case extensions
        case control
        case fork
        case preInstitute = "pre-institute"
        case product
        case instance
        case host
        case house
        case film
        case statute
        case statuteComposition = "statute-composition"
        case none
    }
}

extension Census.Repository.Class {
    public static let libraries: [Self] = [.atom, .standard, .composition, .extensions, .preInstitute]

    public static let computed: [Self] = [.atom, .composition]

    public static let downstream: [Self] = [.product, .instance, .host, .film, .statuteComposition]

    public static let integrated: [Self] = libraries + [.control]
}

extension Census.Repository.Class: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Repository.Class: LosslessStringConvertible {
    public init?(_ description: String) {
        self.init(rawValue: description)
    }
}

extension Census.Repository.Class: JSON.Coded {
    public static var coder: JSON.Choice<Self> { JSON.Choice() }
}
