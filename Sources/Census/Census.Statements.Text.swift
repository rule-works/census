extension Census.Statements {
    public enum Text<Value> {
        case empty
        case written(Value)
    }
}

extension Census.Statements.Text {
    public var value: Value? {
        switch self {
        case .empty: nil
        case .written(let value): value
        }
    }
}

extension Census.Statements.Text: Sendable where Value: Sendable {}
extension Census.Statements.Text: Equatable where Value: Equatable {}
extension Census.Statements.Text: Hashable where Value: Hashable {}
