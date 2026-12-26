public import Census
public import Census_Reader
public import GitHub_API
import HTTP
import HTTP_Client
import HTTP_Client_Network
import Operation
import Operation_Walk
public import Tagged

extension Census.Server {
    /// The fleet as GitHub holds it now: every repository of a control organization and of the accounts named. Archived and disabled repositories are left out, and so are an
    /// account's empty repositories, which have no commit to read. A fork stays: an Institute package may be one, as
    /// a fork of the package it carries on.
    public enum Fleet {}
}

extension Census.Server.Fleet {
    /// The roster of the fleet: every repository of the control organization `control`, with every repository of
    /// `accounts`. Each owner is listed over GitHub's API with its own token; an owner whose private repositories that
    /// token may not read is named to `progress`.
    public static func roster(
        control: GitHub.API.Owner.Login,
        accounts: [GitHub.API.Owner.Login],
        progress: @escaping @Sendable (Swift.String) -> Void = { _ in }
    ) async throws(Census.Server.Error) -> Census.Reader.Roster {
        let http = HTTP.Client.network(limit: 33_554_432, timeout: .seconds(60))
        let unread = { @Sendable (owner: GitHub.API.Owner.Login) in
            progress("the private repositories of \(owner) were not read: its token may be another owner's")
        }
        let first = try Census.Server.Token.read(for: control)
        var repositories = try await listing(control, github: try first.api(over: http), unread: first.own ? nil : unread)
        progress("listed \(repositories.count) repositories of \(control)")
        for account in accounts {
            let token = try Census.Server.Token.read(for: account)
            let listed = try await Self.account(account, github: try token.api(over: http), unread: token.own ? nil : unread)
            progress("listed \(listed.count) repositories of \(account)")
            repositories += listed
        }
        return .init(repositories)
    }

    /// Every repository of `organization` that is neither archived nor disabled.
    static func listing(
        _ organization: GitHub.API.Owner.Login,
        github: GitHub.API,
        unread: (@Sendable (GitHub.API.Owner.Login) -> Void)? = nil
    ) async throws(Census.Server.Error) -> [GitHub.API.Repository.Slug] {
        guard let size = GitHub.API.Page.Size(rawValue: 100), let limit = Operation.Walk.Limit(pages: 100, items: 10_000)
        else { throw .configuration("the listing's limits are out of range") }
        let request = GitHub.API.Organization.Repositories(organization: .init(organization.underlying), type: .all, page: .first, size: size)
        do {
            let summaries = try await GitHub.API.Traversal.walk(
                github.organizations,
                GitHub.API.Organizations.Repositories.self,
                from: request,
                limit: limit,
                duplicate: .first,
                order: .server
            )
            if !summaries.contains(where: { $0.visibility != .public }) { unread?(organization) }
            return summaries.filter { !$0.archived && !$0.disabled }.map { .init(owner: organization, name: $0.name) }
        } catch {
            throw .configuration("cannot list the repositories of \(organization): \(error)")
        }
    }

    /// Every repository of the account `login` that is neither archived nor empty, private ones included when the
    /// token is that account's.
    static func account(
        _ login: GitHub.API.Owner.Login,
        github: GitHub.API,
        unread: (@Sendable (GitHub.API.Owner.Login) -> Void)? = nil
    ) async throws(Census.Server.Error) -> [GitHub.API.Repository.Slug] {
        let listed = try await Census.Server.Placement.entries(of: login, public: false, github: github)
        guard listed.kind != nil else { throw .configuration("cannot list the repositories of \(login): GitHub knows no such owner") }
        if !listed.entries.contains(where: { $0.visibility != .public }) { unread?(login) }
        return listed.entries.filter { !$0.archived && !$0.empty }.map { .init(owner: login, name: $0.name) }
    }
}
