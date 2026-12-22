#if Refresh
    public import Census
    public import ISO_9075_Call_Level_Interface

    extension Census.Writing.Fault {
        public init(
            _ error: ISO.`9075`.Error,
            in tool: Swift.String,
            say: @Sendable (Swift.String) -> Swift.Void
        ) {
            say("\(tool): census could not be written: \(error)")
            self = if case .connection = error { .passing } else { .failed("\(error)") }
        }
    }
#endif
