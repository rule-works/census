import Byte
import Census
import Command
import Git
import GitHub_API
import HTTP
import HTTP_Client
import HTTP_Client_Network
import IETF_RFC_3986
import IETF_RFC_9110
import JSON
import Path
import Product_Macro
import Sweep

extension Census.Server.CLI.Settings {

    enum File: Swift.Sendable, Swift.Equatable {
        case holds(Swift.String)
        case absent
        case unanswered
    }
}
