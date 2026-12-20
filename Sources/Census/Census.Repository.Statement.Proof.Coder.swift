public import JSON

extension Census.Repository.Statement.Proof {
    public struct Coder: Sendable {
        let object = JSON.Object(JSON.Member("tests", JSON.Count()), JSON.Member("passing", JSON.Count()))

        public init() {}
    }
}

extension Census.Repository.Statement.Proof.Coder: JSON.Coding {
    public var shape: JSON.Shape { object.shape }

    public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Census.Repository.Statement.Proof {
        let (tests, passing) = try object.parse(&input)
        guard let proof = Census.Repository.Statement.Proof(tests: tests, passing: passing) else {
            throw .typeMismatch(expected: "passing at most tests", got: "\(passing) of \(tests)")
        }
        return proof
    }

    public func serialize(_ output: borrowing Census.Repository.Statement.Proof, into buffer: inout [Swift.UInt8]) throws(JSON.Error) {
        try object.serialize((output.tests, output.passing), into: &buffer)
    }
}
