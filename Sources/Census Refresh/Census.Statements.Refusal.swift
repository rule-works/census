#if Refresh
    public import Census
    public import ISO_9075_3

    extension Census.Statements.Refusal {
        public init(
            _ error: ISO.`9075`.`3`.Error,
            writing what: Swift.String,
            in tool: Swift.String,
            say: @Sendable (Swift.String) -> Swift.Void
        ) {
            say("\(tool): census could not be written: \(error)")
            if case .connection = error {
                self.init(kind: .passing, reason: "\(what) could not be written just now; try again")
            } else {
                self.init(kind: .failed, reason: "\(what) could not be written: \(error)")
            }
        }
    }
#endif
