#if SQL
    import Cardinal
    import Census
    import JSON
    import Path
    import Text

    extension Census {
        enum Stored {}
    }

    extension Census.Stored {
        static func list(_ list: [Swift.String]) -> Swift.String {
            JSON.array(list.map { JSON.string($0) }).serialize()
        }

        static func strings(_ text: Swift.String) -> [Swift.String] {
            do throws(JSON.Error) {
                return (try JSON.parse(text).array ?? []).compactMap { Swift.String($0) }
            } catch {
                return []
            }
        }

        static func count(_ stored: Swift.Int) -> Cardinal {
            Cardinal(Swift.UInt(Swift.max(0, stored)))
        }

        static func line(_ stored: Swift.Int) -> Text.Line.Number? {
            Text.Line.Number(exactly: stored)
        }

        static func path(_ stored: Swift.String) -> Path::Path? {
            do throws(Path::Path.Error) {
                return try Path::Path(validating: stored)
            } catch {
                return nil
            }
        }
    }
#endif
