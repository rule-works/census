#if Reader
    import Census
    import Census_Reader
    import File_System
    import Testing

    @Suite struct `Census.Defaults Tests` {
        @Test func `Census.Reader.Cache states its defaults`() {
            let value = Census.Reader.Cache(directory: "/tmp/a")
            #expect(value.remote == "https://github.com/")
        }
    }
#endif
