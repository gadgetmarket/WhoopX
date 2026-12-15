// Written by Borel. Do not edit: Borel rewrites this file on every build.
import Foundation

/// Outside services through the keys this app's owner saved under Tools > Keys in
/// Borel, by name. The key itself never reaches the app: Borel adds it on its
/// server and calls only the address it was saved for.
///
///     let data = try await BorelKeys.fetch("alphavantage", path: "/query", query: ["function": "GLOBAL_QUOTE", "symbol": "IBM"])
///     let quote = try await BorelKeys.decode(Quote.self, from: "alphavantage", path: "/query", query: ["symbol": "IBM"])
enum BorelKeys {
    static func fetch(_ name: String, path: String, query: [String: String] = [:], method: String? = nil, body: [String: Any]? = nil) async throws -> Data {
        let trimmed = path.hasPrefix("/") ? String(path.dropFirst()) : path
        var components = URLComponents(url: BorelConfig.keysURL.appendingPathComponent(name), resolvingAgainstBaseURL: false)!
        components.path += "/" + trimmed
        if !query.isEmpty { components.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) } }
        guard let url = components.url else { throw BorelError(message: "That address can't be reached from this app.") }
        var req = URLRequest(url: url)
        // A body is never sent with GET (URLSession refuses it): it goes as POST unless a method is named.
        req.httpMethod = method ?? (body == nil ? "GET" : "POST")
        req.timeoutInterval = 20
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: req)
        } catch {
            throw BorelError(message: "Couldn't connect, so check your connection and try again.")
        }
        let http = response as? HTTPURLResponse
        let status = http?.statusCode ?? 0
        if http?.value(forHTTPHeaderField: "X-Borel-Refusal") != nil {
            struct Refusal: Decodable { let error: String? }
            throw BorelError(message: (try? JSONDecoder().decode(Refusal.self, from: data))?.error ?? "This isn't available right now, so please try again later.")
        }
        guard (200..<300).contains(status) else {
            switch status {
            case 401, 403: throw BorelError(message: "The service turned this app's key down, so the app's owner needs to check it in Borel.")
            case 429: throw BorelError(message: "The service is busy right now, so please try again in a moment.")
            case 404: throw BorelError(message: "That wasn't found, so it may have been removed.")
            case 400..<500: throw BorelError(message: "The service couldn't do that, so please check what was entered.")
            default: throw BorelError(message: "The service isn't answering right now, so please try again later.")
            }
        }
        return data
    }

    static func decode<T: Decodable>(_ type: T.Type, from name: String, path: String, query: [String: String] = [:]) async throws -> T {
        let data = try await fetch(name, path: path, query: query)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw BorelError(message: "The service answered in a way this app can't read yet.")
        }
    }
}
