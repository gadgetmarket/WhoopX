// Written by Borel. Do not edit: Borel rewrites this file on every build.
import Foundation

/// This app's database. Every table has row-level security, so a query only
/// ever sees what the signed-in person may see.
///
///     struct Habit: Codable, Identifiable { let id: String; var title: String }
///     let habits: [Habit] = try await BorelDB.from("habits").select().order("created_at").fetch()
///     try await BorelDB.from("habits").insert(["title": "Read"])
enum BorelDB {
    static func from(_ table: String) -> Query { Query(table: table) }

    struct Query {
        let table: String
        private var params: [URLQueryItem] = []

        init(table: String) { self.table = table }

        func select(_ columns: String = "*") -> Query { adding("select", columns) }
        func eq(_ column: String, _ value: CustomStringConvertible) -> Query { adding(column, "eq.\(value)") }
        func neq(_ column: String, _ value: CustomStringConvertible) -> Query { adding(column, "neq.\(value)") }
        func order(_ column: String, ascending: Bool = false) -> Query { adding("order", "\(column).\(ascending ? "asc" : "desc")") }
        func limit(_ count: Int) -> Query { adding("limit", String(count)) }

        func fetch<T: Decodable>(_ type: T.Type = T.self) async throws -> T {
            let data = try await send(method: "GET", body: nil)
            return try BorelDB.decoder.decode(T.self, from: data)
        }

        /// One row (["title": "Read"]), several ([["title": "Read"], ["title": "Run"]]), or Encodable values
        /// (a struct, or an array of them) whose property names are the columns.
        @discardableResult
        func insert(_ row: [String: Any]) async throws -> Data {
            try await send(method: "POST", body: try BorelDB.json(row), prefer: "return=representation")
        }

        @discardableResult
        func insert(_ rows: [[String: Any]]) async throws -> Data {
            try await send(method: "POST", body: try BorelDB.json(rows), prefer: "return=representation")
        }

        @discardableResult
        func insert<T: Encodable>(_ value: T) async throws -> Data {
            try await send(method: "POST", body: try BorelDB.encoder.encode(value), prefer: "return=representation")
        }

        @discardableResult
        func update(_ changes: [String: Any]) async throws -> Data {
            try await send(method: "PATCH", body: try BorelDB.json(changes), prefer: "return=representation")
        }

        @discardableResult
        func update<T: Encodable>(_ changes: T) async throws -> Data {
            try await send(method: "PATCH", body: try BorelDB.encoder.encode(changes), prefer: "return=representation")
        }

        func delete() async throws {
            _ = try await send(method: "DELETE", body: nil)
        }

        private func adding(_ name: String, _ value: String) -> Query {
            var copy = self
            copy.params.append(URLQueryItem(name: name, value: value))
            return copy
        }

        private func send(method: String, body: Data?, prefer: String? = nil) async throws -> Data {
            var components = URLComponents(url: BorelConfig.dataApiURL.appendingPathComponent(table), resolvingAgainstBaseURL: false)!
            if !params.isEmpty { components.queryItems = params }
            var req = URLRequest(url: components.url!)
            req.httpMethod = method
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            if let prefer { req.setValue(prefer, forHTTPHeaderField: "Prefer") }
            if let token = await BorelAuth.shared.accessToken() {
                req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            }
            if let body { req.httpBody = body }
            let (data, response) = try await URLSession.shared.data(for: req)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard (200..<300).contains(status) else {
                throw BorelError(message: status == 401 || status == 403 ? "Please sign in to do that." : "Couldn't reach your data. Please try again.")
            }
            return data
        }
    }

    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    /// A row as JSON. Dates, UUIDs, URLs and nil become what Postgres reads, where JSONSerialization alone
    /// would stop the app on the first Date.
    static func json(_ value: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: plain(value))
    }

    private static func plain(_ value: Any) -> Any {
        switch value {
        case let date as Date: return ISO8601DateFormatter().string(from: date)
        case let uuid as UUID: return uuid.uuidString
        case let url as URL: return url.absoluteString
        case let dict as [String: Any]: return dict.mapValues { plain($0) }
        case let list as [Any]: return list.map { plain($0) }
        case let n as NSNumber: return n
        case let s as String: return s
        case is NSNull: return NSNull()
        default:
            let mirror = Mirror(reflecting: value)
            if mirror.displayStyle == .optional { return mirror.children.first.map { plain($0.value) } ?? NSNull() }
            return String(describing: value)
        }
    }

    /// Reads Postgres's own timestamps ("2026-10-11T23:21:55.123456+00:00", which .iso8601 refuses before
    /// iOS 18) and days ("2026-10-11") into Date.
    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            if let date = parseDate(text) { return date }
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Not a date: \(text)"))
        }
        return d
    }()

    static func parseDate(_ text: String) -> Date? {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: text) { return date }
        if let date = ISO8601DateFormatter().date(from: text) { return date }
        let day = ISO8601DateFormatter()
        day.formatOptions = [.withFullDate]
        return day.date(from: text)
    }
}
