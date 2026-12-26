#if Store
    import Cardinal
    import Census
    import Census_Store
    import Tagged
    import Testing

    @Suite struct `Census.Defaults Tests` {
        @Test func `Census.Query.Allocations states its defaults`() {
            let value = Census.Query.Allocations()
            #expect(value.repository == nil)
            #expect(value.limit == Census.Allocations.bound)
            #expect(value.after == 0)
        }

        @Test func `Census.Query.Built states its defaults`() {
            let value = Census.Query.Built(kind: .linux)
            #expect(value.limit == 60)
        }

        @Test func `Census.Query.Results states its defaults`() {
            let value = Census.Query.Results(repository: "invented/alpha", kind: nil)
            #expect(value.limit == nil)
        }
    }
#endif
