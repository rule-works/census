#if Refresh
    import Census
    import Census_Refresh
    import GitHub_API
    import Testing

    @Suite struct `Census.Defaults Tests` {
        @Test func `Census.Refresh.Held states its defaults`() {
            let value = Census.Refresh.Held(reader: Census.Revision.Facts.version, heads: [:])
            #expect(value.owners.isEmpty)
        }
    }
#endif
