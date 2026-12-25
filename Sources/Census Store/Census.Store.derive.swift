#if Store
    public import Census
    import ISO_9075_3
    import Tagged

    extension Census.Store {
        public func derive(saying say: @Sendable (Swift.String) -> Swift.Void) async {
            do throws(ISO.`9075`.`3`.Error) {
                if let run = try await derive() { say("census: run \(run.underlying) was derived") }
            } catch {
                say("census: the latest run was not derived: \(error)")
            }
        }
    }
#endif
