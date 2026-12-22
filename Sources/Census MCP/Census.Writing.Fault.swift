#if MCP
    public import Census

    extension Census.Writing.Fault {
        public func answer(writing what: Swift.String) -> Swift.String { Self.answer(self, writing: what) }

        static func answer(_ fault: Self, writing what: Swift.String) -> Swift.String {
            switch fault {
            case .passing: "\(what) could not be written just now; try again"
            case .failed(let reason): "\(what) could not be written: \(reason)"
            }
        }
    }
#endif
