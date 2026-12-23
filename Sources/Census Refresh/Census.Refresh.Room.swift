#if Refresh
    public import Cardinal
    public import Census
    import Time

    extension Census.Refresh {
        public struct Room: Swift.Sendable {
            public let bound: Cardinal
            let used: @Sendable () async -> Cardinal?
            let reclaim: @Sendable (Cardinal) async -> Void

            public init(
                bound: Cardinal,
                used: @escaping @Sendable () async -> Cardinal?,
                reclaim: @escaping @Sendable (_ keeping: Cardinal) async -> Void
            ) {
                self.bound = bound
                self.used = used
                self.reclaim = reclaim
            }
        }
    }

    extension Census.Refresh {
        static var rest: Swift.Int64 { 3_600 }

        func admit() async throws(Failure) {
            guard let room else { return }
            guard let used = await room.used() else { throw .database("the size of the database could not be measured") }
            let (held, most) = (Swift.Int(clamping: used), Swift.Int(clamping: room.bound))
            if held >= most {
                reclaim(room)
                say("census: the database holds \(held) bytes and census writes nothing from \(most) on")
                throw .full("the database holds \(held) bytes; census writes nothing from \(most) bytes on, and makes room")
            }
            if held >= most / 4 * 3 {
                reclaim(room)
                say("census: the database holds \(held) bytes of the \(most) at which census stops writing")
            }
        }

        func reclaim(_ room: Room) {
            guard reclaiming == nil, reclaimed.map({ now().seconds - $0.seconds >= Self.rest }) ?? true else { return }
            reclaimed = now()
            reclaiming = Task { await self.make(room) }
        }

        func make(_ room: Room) async {
            await enter()
            await room.reclaim(kept)
            leave()
            reclaiming = nil
            let left = await room.used().map { Swift.String(Swift.Int(clamping: $0)) } ?? "an unknown number of"
            say("census: room was made; the database holds \(left) bytes")
        }
    }
#endif
