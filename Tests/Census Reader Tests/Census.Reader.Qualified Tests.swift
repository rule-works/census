#if Reader
    import Census
    import Testing

    @testable import Census_Reader

    @Suite struct `Census.Reader.Qualified Tests` {
        @Test func `a name after a module is read whole, without backticks, with each name that leads to it`() {
            let text = "extension T: Observer::Observer.`Protocol` { let r: Observer::Observer.Registrar }"
            #expect(
                Census.Reader.Qualified.written(in: text).map(\.name) == ["Observer", "Observer.Protocol", "Observer", "Observer.Registrar"]
            )
        }

        @Test func `the name ends at the first character that is no part of it`() {
            #expect(Census.Reader.Qualified.written(in: "M::_held() M::Box<Int>.Inner M::").map(\.name) == ["_held", "Box"])
        }
    }
#endif
