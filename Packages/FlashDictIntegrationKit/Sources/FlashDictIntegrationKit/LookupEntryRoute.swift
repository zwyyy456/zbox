import Foundation

nonisolated struct LookupEntryRoute: Equatable, Sendable {
    let term: String
    let anchor: String?

    init?(url: URL) {
        guard url.scheme?.lowercased() == "entry" else { return nil }
        var value = url.absoluteString
        value.removeFirst("entry://".count)
        value = value.removingPercentEncoding ?? value

        if let queryIndex = value.firstIndex(of: "?") {
            value = String(value[..<queryIndex])
        }
        var anchor: String?
        if let hashIndex = value.firstIndex(of: "#") {
            let rawAnchor = String(value[value.index(after: hashIndex)...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            anchor = rawAnchor.isEmpty ? nil : rawAnchor
            value = String(value[..<hashIndex])
        }
        let term = value
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard term.isEmpty == false else { return nil }
        self.term = term
        self.anchor = anchor
    }
}
