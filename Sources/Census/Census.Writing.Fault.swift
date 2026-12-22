extension Census.Writing {
    public enum Fault: Swift.Error, Swift.Hashable, Swift.Sendable {
        case passing
        case failed(Swift.String)
    }
}
