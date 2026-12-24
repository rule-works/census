#if Site && ISO_9075
    import Byte
    import Cardinal
    import Census
    import Census_Site
    import JSON
    import Testing

    @Suite(.timeLimit(.minutes(1))) struct `Census.Site.Written Tests` {
        static func matches(_ count: Int) -> Census.Interface.Matches {
            Census.Interface.Matches(
                words: ["run", "\"matches\":[]"],
                matches: (0..<count).map { index in
                    Census.Interface.Match(repository: "stack/alpha", module: "Alpha", kind: "func", name: "run\(index)()", declaration: "func run\(index)()")
                },
                left: 7
            )
        }

        @Test(arguments: [0, 1, 200, 201, 450]) func `an answer written in parts is the answer written whole`(count: Int) async {
            let matches = Self.matches(count)
            var bytes: [Byte] = []
            var parts = 0
            for await part in Census.Interface.Matches.Chunks(matches) {
                bytes += part
                parts += 1
            }
            #expect(bytes == [Byte](utf8: matches.json.serialize()))
            #expect(parts == Swift.max(1, (count + 199) / 200))
        }
    }
#endif
