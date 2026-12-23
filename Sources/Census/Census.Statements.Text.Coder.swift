public import JSON

extension Census.Statements.Text where Value: JSON.Coded {
    public struct Coder: Sendable {
        public init() {}
    }
}

extension Census.Statements.Text.Coder: JSON.Coding {
    public var shape: JSON.Shape { Value.shape }

    public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Census.Statements.Text<Value> {
        try parse(json: JSON.Tree().parse(&input))
    }

    public func parse(json: JSON) throws(JSON.Error) -> Census.Statements.Text<Value> {
        json.isString && Swift.String(json).isEmpty ? .empty : .written(try Value(json: json))
    }

    public func serialize(_ output: borrowing Census.Statements.Text<Value>, into buffer: inout [Swift.UInt8]) throws(JSON.Error) {
        switch copy output {
        case .empty: try JSON.String().serialize("", into: &buffer)
        case .written(let value): try Value.coder.serialize(value, into: &buffer)
        }
    }
}

extension Census.Statements.Text: JSON.Coded where Value: JSON.Coded {
    public static var coder: Coder { Coder() }
}
