public import Census
import Environment
import IETF_RFC_3986
public import Path
public import PostgreSQL
public import PostgreSQL_SQL

extension Census.Server {
    public enum Database: Swift.Hashable, Swift.Sendable {
        case postgreSQL(PostgreSQL.Configuration)
        case sqlite(Path::Path)
    }
}

extension Census.Server.Database {
    public init(_ text: Swift.String, password: Swift.String?) throws(Census.Server.Error) {
        guard text.hasPrefix("postgres://") || text.hasPrefix("postgresql://") else {
            do throws(Path::Path.Error) {
                self = .sqlite(try Path::Path(validating: text))
            } catch {
                throw .configuration("\(text) is no PostgreSQL URL and no path: \(error)")
            }
            return
        }
        var configuration: PostgreSQL.Configuration
        do throws(PostgreSQL.Configuration.Error) {
            let uri: IETF.RFC.`3986`.URI
            do {
                uri = try IETF.RFC.`3986`.URI(text)
            } catch {
                throw .invalidURI(error)
            }
            configuration = try PostgreSQL.Configuration(uri)
        } catch {
            throw .configuration("\(error)")
        }
        guard configuration.password == nil else {
            throw .configuration("the database URL holds a password: set POSTGRES_PASSWORD instead")
        }
        configuration.password = password
        self = .postgreSQL(configuration)
    }
}
