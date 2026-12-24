public import JSON

extension Census.Measure.Factor {
    public struct Coder: Sendable {
        let count = JSON.Count()

        public init() {}
    }
}

extension Census.Measure.Factor.Coder: JSON.Coding {
    public var shape: JSON.Shape { count.shape }

    public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Census.Measure.Factor {
        .init(thousandths: try count.parse(&input))
    }

    public func serialize(_ output: borrowing Census.Measure.Factor, into buffer: inout [Swift.UInt8]) throws(JSON.Error) {
        try count.serialize(output.thousandths, into: &buffer)
    }
}
