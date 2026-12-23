#if Refresh
    public import Cardinal
    public import Census

    extension Census.Refresh {
        public struct Room: Swift.Sendable {
            public let bound: Cardinal
            let used: @Sendable () async -> Cardinal?

            public init(bound: Cardinal, used: @escaping @Sendable () async -> Cardinal?) {
                self.bound = bound
                self.used = used
            }
        }
    }

    extension Census.Refresh.Room {
        func check(say: @Sendable (Swift.String) -> Void) async throws(Census.Refresh.Failure) {
            guard let used = await used() else { return }
            let (held, most) = (Swift.Int(clamping: used), Swift.Int(clamping: bound))
            guard held < most else {
                say("census: the database holds \(held) bytes and census writes nothing from \(most) on")
                throw .full("the database holds \(held) bytes; census writes nothing from \(most) bytes on")
            }
            if held >= most / 4 * 3 { say("census: the database holds \(held) bytes of the \(most) at which census stops writing") }
        }
    }
#endif
