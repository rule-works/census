#if Store
    public import Census
    import GitHub_API
    import Tagged

    extension Census.Store {
        public func green() async -> [Swift.String: Swift.String] {
            guard
                let built = try? await built(kind: .linux, limit: 60),
                let placements = try? await placements()
            else { return [:] }
            let open = Swift.Set(placements.filter { $0.visibility == .public }.map { $0.repository.description.lowercased() })
            var heads: [Swift.String: Swift.String] = [:]
            for each in built.sorted(by: { ($0.started ?? $0.at) < ($1.started ?? $1.at) }) {
                for result in each.states where result.state != .red && !result.head.isEmpty && open.contains(result.repository.underlying.lowercased()) {
                    heads[result.repository.underlying] = result.head
                }
            }
            return heads
        }
    }
#endif
