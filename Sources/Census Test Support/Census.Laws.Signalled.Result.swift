#if Store && Rules
    import Cardinal
    import Census

    extension Census.Laws.Signalled {
        struct Result: Sendable {
            let state: Census.Check.State
            let day: Int64
            var head: UInt = 501
            var reason: Census.Result.Reason?
            var detail: Swift.String = ""
            var seconds: Cardinal?
        }
    }
#endif
