public import Cardinal
public import JSON
import JSON_Macros

extension Census {
    @Coded
    public struct Sweeps: Hashable, Sendable {
        public let database: Cardinal?
        public let sweeps: [Census.Sweep.Held]

        public init(database: Cardinal?, sweeps: [Census.Sweep.Held]) {
            self.database = database
            self.sweeps = sweeps
        }
    }
}

extension Census.Sweeps: JSON.Coded {}
