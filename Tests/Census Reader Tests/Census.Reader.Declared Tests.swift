#if Reader && Store && Rules
    import Census
    import Testing

    import Census_Reader

    @Suite
    struct `Census.Reader.Declared Tests` {
        @Test
        func `values, tables, lists of cases and texts are declarations, and a computation is not`() {
            let found = Census.Reader.Declared.all(
                in: """
                    extension Color {
                        static var all: [Color] { [.red, Color.blue] }
                        var name: String { switch self { case .red: "red"; case .blue: "blue" } }
                        static func origin() -> Point { .init(x: 0, y: -1) }
                        func doubled(_ value: Int) -> Int { value * 2 }
                        var hex: String { render(self) }
                    }
                    """
            )
            #expect(found.map(\.name).sorted() == ["all", "name", "origin()"])
        }
    }
#endif
