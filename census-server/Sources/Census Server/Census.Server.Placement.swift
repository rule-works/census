import Byte
import Cardinal
public import Census
import Census_Inventory
public import GitHub_API
public import HTTP
public import HTTP_Client
import IETF_RFC_3986
import IETF_RFC_9110
public import JSON
import Tagged
public import Time

extension Census.Server {
    public enum Placement {}
}

extension Census.Server.Placement {
    /// Where every repository of `owners` is held. `access` answers GitHub as an owner's token reads it, and whether
    /// that token is the owner's own. An owner that lists no private repository to a token that is not its own is not
    /// read in full: the listing names it as unread, and none of its repositories leaves the inventory.
    public static func listing(
        owners: [GitHub.API.Owner.Login],
        public: Swift.Bool = false,
        at: Time.Instant,
        access: (GitHub.API.Owner.Login) throws(Census.Server.Error) -> (github: GitHub.API, own: Swift.Bool),
        progress: @escaping @Sendable (Swift.String) -> Void = { _ in }
    ) async throws(Census.Server.Error) -> Census.Placement.Listing {
        guard !owners.isEmpty else { throw .configuration("no owner is named to list") }
        var placements: [Census.Placement] = []
        var listed: [GitHub.API.Owner.Login] = []
        var gone: [GitHub.API.Owner.Login] = []
        var unread: [GitHub.API.Owner.Login] = []
        for owner in owners {
            let (github, own) = try access(owner)
            let read = try await Self.entries(of: owner, public: `public`, github: github)
            guard read.kind != nil else {
                progress("GitHub knows no owner \(owner): its repositories leave the inventory")
                gone.append(owner)
                continue
            }
            let repositories = read.entries.map { Self.placement($0, of: owner) }
            progress("placed \(repositories.count) repositories of \(owner), \(repositories.count { $0.visibility != .public }) of them not public")
            placements += repositories
            listed.append(owner)
            if !`public`, !own, !repositories.contains(where: { $0.visibility != .public }) {
                progress("the private repositories of \(owner) were not read: its token may be another owner's; none of its repositories leaves the inventory")
                unread.append(owner)
            }
        }
        return Census.Placement.Listing(owners: listed, placements: placements, at: at, complete: !`public`, public: true, gone: gone, unread: unread)
    }

    static func entries(
        of owner: GitHub.API.Owner.Login,
        public: Swift.Bool,
        github: GitHub.API
    ) async throws(Census.Server.Error) -> (kind: GitHub.API.Owner.Kind?, entries: [GitHub.API.Owner.Repositories.Entry]) {
        var request: GitHub.API.Owner.Repositories? = .init(owner: owner, public: `public`)
        var kind: GitHub.API.Owner.Kind?
        var entries: [GitHub.API.Owner.Repositories.Entry] = []
        var total: Cardinal = 0
        var pages = 0
        while let asked = request {
            guard pages < 1_000 else { throw .configuration("GitHub lists more than 1000 pages of repositories of \(owner)") }
            let page: GitHub.API.Owner.Repositories.Page
            do throws(GitHub.API.Failure) {
                page = try await github.owners.repositories(asked)
            } catch {
                throw .configuration("GitHub's GraphQL API answered: \(error)")
            }
            guard let found = page.kind else { return (nil, []) }
            kind = found
            total = page.total
            entries += page.entries
            pages += 1
            request = asked.next(after: page)
        }
        guard Cardinal(UInt(entries.count)) == total else {
            throw .configuration("GitHub listed \(entries.count) of the \(total) repositories of \(owner): the listing is not whole")
        }
        return (kind, entries)
    }

    public static func placement(_ entry: GitHub.API.Owner.Repositories.Entry, of owner: GitHub.API.Owner.Login) -> Census.Placement {
        Census.Placement(
            repository: .init(owner: owner, name: entry.name),
            visibility: entry.visibility,
            archived: entry.archived,
            description: entry.description,
            id: Swift.Int(clamping: entry.id.underlying)
        )
    }

    public static func owners(from address: Swift.String, http: HTTP.Client) async throws(Census.Server.Error) -> [GitHub.API.Owner.Login] {
        let owners = (try await Self.document(from: address, http: http)["owners"].array ?? []).map { Swift.String($0) }.filter { !$0.isEmpty }
        guard !owners.isEmpty else { throw .configuration("\(address) names no owner") }
        return owners.map { GitHub.API.Owner.Login($0) }
    }

    public static func held(from address: Swift.String, http: HTTP.Client) async throws(Census.Server.Error) -> [Census.Placement] {
        try Self.held(try await Self.document(from: address, http: http), from: address)
    }

    public static func held(_ document: JSON, from address: Swift.String) throws(Census.Server.Error) -> [Census.Placement] {
        var placements: [Census.Placement] = []
        for row in document["placement"].array ?? [] {
            guard
                let repository = GitHub.API.Repository.Slug(Swift.String(row["repository"])),
                let visibility = GitHub.API.Repository.Visibility(rawValue: Swift.String(row["visibility"])),
                let archived = Bool(row["archived"])
            else { throw .configuration("\(address) holds a repository that census cannot read") }
            let description = row["description"].isString && !Swift.String(row["description"]).isEmpty ? Swift.String(row["description"]) : nil
            do throws(Census.Inventory.Error) {
                placements.append(
                    .init(repository: repository, visibility: visibility, archived: archived, description: description, statement: try .init(row, of: repository))
                )
            } catch {
                throw .configuration("\(address): \(error)")
            }
        }
        return placements
    }

    static func document(from address: Swift.String, http: HTTP.Client) async throws(Census.Server.Error) -> JSON {
        let resource: IETF.RFC.`3986`.URI
        do throws(IETF.RFC.`3986`.Error) {
            resource = try IETF.RFC.`3986`.URI(address)
        } catch {
            throw .configuration("\(address) is no address: \(error)")
        }
        var headers = IETF.RFC.`9110`.Message.Headers()
        do throws(IETF.RFC.`9110`.Field.Error) {
            headers.append(try .init(name: "User-Agent", value: "census"))
        } catch {
            throw .configuration("a header of the request to \(address) could not be written")
        }
        let message = IETF.RFC.`9110`.Message.Request<[Byte]>(method: .get, target: .resource(resource), headers: headers, content: nil)
        let response: IETF.RFC.`9110`.Message.Response<[Byte]>
        do throws(HTTP.Client.Error) {
            response = try await http.send(message)
        } catch {
            throw .configuration("\(address) could not be reached: \(error)")
        }
        guard response.status.isSuccessful else { throw .configuration("\(address) answered \(response.status.code)") }
        do throws(JSON.Error) {
            return try JSON.parse(Swift.String(decoding: (response.content ?? []).map(\.underlying), as: Swift.UTF8.self))
        } catch {
            throw .configuration("\(address) answered what is no JSON")
        }
    }
}
