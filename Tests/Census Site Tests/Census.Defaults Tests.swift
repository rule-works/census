#if IETF_RFC_9110
    import Census
    import Census_API
    import Census_HTML
    import Census_Routing
    import GitHub_API
    import Testing

    @Suite struct `Census.Defaults Tests` {
        @Test func `Census.Pages.Asked states its defaults`() {
            let value = Census.Pages.Asked(call: .entry(.init(repository: "invented/alpha")), form: .page)
            #expect(value.order == nil)
            #expect(value.platform == nil)
            #expect(value.organization == nil)
        }

        @Test func `Census.Pages.Page.Shown states its defaults`() {
            let value = Census.Pages.Page.Shown()
            #expect(value.organization == nil)
            #expect(value.platform == nil)
            #expect(value.order == nil)
        }

        @Test func `Census.Repository.Segments states its defaults`() {
            let value = Census.Repository.Segments()
            #expect(value.ending.isEmpty)
        }
    }
#endif
