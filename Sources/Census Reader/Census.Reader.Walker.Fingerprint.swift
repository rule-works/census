#if Reader
    internal import Census

    extension Census.Reader.Walker {
        struct Fingerprint {
            private var hash: Swift.UInt64 = 0xcbf2_9ce4_8422_2325
            private(set) var count = 0
        }
    }

    extension Census.Reader.Walker.Fingerprint {
        static func mix(_ text: Swift.String, into print: inout Self) {
            for byte in text.utf8 { step(Swift.UInt64(byte), into: &print) }
            step(0xff, into: &print)
            print.count += 1
        }

        private static func step(_ value: Swift.UInt64, into print: inout Self) {
            print.hash ^= value
            print.hash = print.hash &* 0x0000_0100_0000_01b3
        }

        static func text(_ print: Self) -> Swift.String {
            let hex = Swift.String(print.hash, radix: 16)
            return Swift.String(repeating: "0", count: 16 - hex.utf8.count) + hex
        }
    }
#endif
