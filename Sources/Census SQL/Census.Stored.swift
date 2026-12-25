#if SQL
    import Cardinal
    public import Census
    import Git
    import JSON
    import Optic
    import Path
    public import SQL
    import Sweep
    import Text

    extension Census {
        enum Stored {}

        public static func read<Row: SQL::SQL.Mapped>(_ row: Row) -> Row.Value? {
            do throws(SQL::SQL.Unreadable) {
                return try row.value()
            } catch {
                return nil
            }
        }
    }

    extension Census.Stored {

        static var cardinal: Optic<Swift.Int, Swift.Int, Cardinal, Cardinal>.Isomorphism.Partial<Negative, Never> {
            .init(
                forward: { stored throws(Negative) in
                    guard let count = Swift.UInt(exactly: stored) else { throw Negative() }
                    return Cardinal(count)
                },
                backward: { Swift.Int(clamping: $0) }
            )
        }

        static var cardinalIfAny: Optic<Swift.Int?, Swift.Int?, Cardinal?, Cardinal?>.Isomorphism.Partial<Never, Never> {
            .init(
                forward: { $0.flatMap { Swift.UInt(exactly: $0) }.map(Cardinal.init) },
                backward: { $0.map { Swift.Int(clamping: $0) } }
            )
        }

        static var counted: Optic<Swift.Int, Swift.Int, Cardinal, Cardinal>.Isomorphism.Partial<Never, Never> {
            .init(forward: { count($0) }, backward: { Swift.Int(clamping: $0) })
        }

        static var commitIfAny: Optic<Swift.String?, Swift.String?, Git.Object.ID?, Git.Object.ID?>.Isomorphism.Partial<Never, Never> {
            .init(forward: { $0.flatMap(Git.Object.ID.init(rawValue:)) }, backward: { $0?.description })
        }

        static var kind: Optic<Swift.String, Swift.String, Census.Check.Kind?, Census.Check.Kind?>.Isomorphism.Partial<Never, Never> {
            .init(forward: { Census.Check.Kind(rawValue: $0) }, backward: { $0?.description ?? "" })
        }

        static var load: Optic<Swift.String?, Swift.String?, Census.Measure.Load?, Census.Measure.Load?>.Isomorphism.Partial<Never, Never> {
            .init(forward: { $0.flatMap(Census.Measure.Load.init(rawValue:)) }, backward: { $0?.description })
        }

        static var factor: Optic<Swift.Int?, Swift.Int?, Census.Measure.Factor?, Census.Measure.Factor?>.Isomorphism.Partial<Never, Never> {
            .init(
                forward: { $0.flatMap { Swift.UInt(exactly: $0) }.map { .init(thousandths: Cardinal($0)) } },
                backward: { $0.map { Swift.Int(clamping: $0.thousandths) } }
            )
        }

        static var day: Optic<Swift.Int, Swift.Int, Census.Result.Day.Number, Census.Result.Day.Number>.Isomorphism.Partial<Never, Never> {
            .init(forward: { .init($0) }, backward: { $0.underlying })
        }

        static var run: Optic<Swift.Int, Swift.Int, Census.Run.ID, Census.Run.ID>.Isomorphism.Partial<Never, Never> {
            .init(forward: { .init($0) }, backward: { $0.underlying })
        }

        static func joined(
            by separator: Character
        ) -> Optic<Swift.String, Swift.String, [Swift.String], [Swift.String]>.Isomorphism.Partial<Never, Never> {
            .init(
                forward: { $0.split(separator: separator).map(Swift.String.init) },
                backward: { $0.joined(separator: Swift.String(separator)) }
            )
        }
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

        static func tests(_ tests: [Sweep::Sweep.Unpassed]) -> Swift.String {
            JSON.array(tests.map(\.json)).serialize()
        }

        static func unpassed(_ text: Swift.String) -> [Sweep::Sweep.Unpassed]? {
            do throws(JSON.Error) {
                return try (try JSON.parse(text).array ?? []).map { row throws(JSON.Error) in try Sweep::Sweep.Unpassed(json: row) }
            } catch {
                return nil
            }
        }

        static func answers(_ text: Swift.String) -> [Census.RFC.Answer]? {
            do throws(JSON.Error) {
                return try (try JSON.parse(text).array ?? []).map { row throws(JSON.Error) in try Census.RFC.Answer(json: row) }
            } catch {
                return nil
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
