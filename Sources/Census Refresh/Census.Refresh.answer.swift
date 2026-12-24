#if Refresh
    public import Census
    import Census_Store
    public import GitHub_API
    import IETF_RFC_9110
    import ISO_9075_Call_Level_Interface
    import Tagged
    import Time

    extension Census.Refresh {
        public func changed(_ event: GitHub.API.Webhook.Repository) async -> Swift.Bool {
            let named = [event.slug, event.former].compactMap { $0 }.map { Census.Repository.ID($0.description) }
            guard named.contains(where: holds) else { return false }
            let earlier = noticing
            let task = Task {
                _ = await earlier?.value
                return await self.notice(event)
            }
            noticing = task
            return await task.value
        }

        func notice(_ event: GitHub.API.Webhook.Repository) async -> Swift.Bool {
            let answer = await Self.answer(event, of: source)
            let changed: Swift.Bool
            do throws(ISO.`9075`.Error) {
                switch try await Self.notice(event, answered: answer, owners: source.owners, at: now(), on: database) {
                case .success(let written):
                    changed = written

                case .failure(let refusal):
                    say("census: a repository event (\(event.action)) was refused: \(refusal)")
                    return false
                }
            } catch {
                say("census: a repository event (\(event.action)) could not be kept: \(error)")
                return false
            }
            stand(after: event, answer)
            guard changed else { return false }
            say("census: a repository event (\(event.action)) changed the inventory")
            stores += 1
            derive()
            if case .found(let placement) = answer, !placement.archived { signal.yield() }
            return true
        }

        func stand(after event: GitHub.API.Webhook.Repository, _ answer: Census.Placement.Answer) {
            guard !fleet.isEmpty, answer != .unknown else { return }
            let left = Swift.Set([event.slug, event.former].compactMap { $0?.description.lowercased() })
            fleet = fleet.filter { !left.contains($0.underlying.lowercased()) }
            guard case .found(let placement) = answer, !placement.archived else { return }
            let repository = Census.Repository.ID(placement.repository.description)
            if holds(repository) { fleet.insert(repository) }
        }

        static func answer(_ event: GitHub.API.Webhook.Repository, of source: Source) async -> Census.Placement.Answer {
            let github: GitHub.API
            do throws(Census.Refresh.Failure) {
                github = try source.api { reason in .listing(reason) }
            } catch {
                return .unknown
            }
            do throws(GitHub.API.Failure) {
                return .found(Census.Placement(try await github.repositories.identified(event.id)))
            } catch {
                guard case .refused(_, let status) = error, status == .notFound else { return .unknown }
            }
            do throws(GitHub.API.Failure) {
                let named = try await github.repositories.metadata(event.slug)
                return named.id == event.id ? .found(Census.Placement(named)) : .missing
            } catch {
                guard case .refused(_, let status) = error, status == .notFound || status.isRedirection else { return .unknown }
                return .missing
            }
        }

        static func notice<Database: ISO.`9075`.Database>(
            _ event: GitHub.API.Webhook.Repository,
            answered answer: Census.Placement.Answer,
            owners: [GitHub.API.Owner.Login],
            at: Time.Instant,
            on database: Database
        ) async throws(ISO.`9075`.Error) -> Swift.Result<Swift.Bool, Census.Repository.Statement.Refusal> {
            try await Census.Store(database).notice(event, answered: answer, owners: owners, at: at)
        }
    }
#endif
