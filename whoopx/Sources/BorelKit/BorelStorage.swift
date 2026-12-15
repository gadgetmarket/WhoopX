// Written by Borel. Do not edit: Borel rewrites this file on every build.
import Foundation

/// This app's file storage: photos, recordings and documents people add. A file belongs to the signed-in person
/// who uploaded it. Keep the address upload returns in a BorelDB column and show it with AsyncImage(url:).
///
///     let url = try await BorelStorage.upload(jpeg, contentType: "image/jpeg")
///     try await BorelDB.from("posts").insert(["photo_url": url.absoluteString, "caption": caption])
enum BorelStorage {
    /// The most one file may be; a video may be bigger (Borel's storage routes say the same).
    static let maxBytes = 25 * 1024 * 1024
    static let maxVideoBytes = 200 * 1024 * 1024

    /// Uploads the bytes and returns the address that shows them. folder groups files (lower-case letters,
    /// digits, - and _); the file's name is made up unless you give one.
    static func upload(_ data: Data, contentType: String = "image/jpeg", folder: String = "uploads", name: String? = nil) async throws -> URL {
        let limit = contentType.lowercased().hasPrefix("video/") ? maxVideoBytes : maxBytes
        guard data.count <= limit else { throw BorelError(message: "That file is too big to upload, so choose a smaller one.") }
        guard let token = await BorelAuth.shared.accessToken() else {
            throw BorelError(message: "Please sign in to upload files.")
        }
        let bucket = bucketName(folder)
        let owner = BorelAuth.currentUserId.map(segment) ?? "files"
        let file = segment(name ?? (UUID().uuidString.lowercased() + fileExtension(contentType)))
        let path = "\(owner)/\(file)"
        let body: [String: Any] = ["bucket": bucket, "path": path, "contentType": contentType, "size": data.count]
        let signed = try await call("presign", body, token: token, failure: "That file couldn't be saved, so please try again.")
        struct Signed: Decodable { let uploadUrl: String }
        guard let target = (try? JSONDecoder().decode(Signed.self, from: signed)).flatMap({ URL(string: $0.uploadUrl) }) else {
            throw BorelError(message: "That file couldn't be saved, so please try again.")
        }
        var put = URLRequest(url: target)
        put.httpMethod = "PUT"
        put.setValue(contentType, forHTTPHeaderField: "Content-Type")
        let status: Int
        do {
            let (_, response) = try await URLSession.shared.upload(for: put, from: data)
            status = (response as? HTTPURLResponse)?.statusCode ?? 0
        } catch {
            throw BorelError(message: "Couldn't reach this app's files, so check your connection and try again.")
        }
        guard (200..<300).contains(status) else {
            throw BorelError(message: "That file couldn't be saved, so please try again.")
        }
        _ = try? await call("confirm", body, token: token, failure: "That file couldn't be saved, so please try again.")
        return url(for: path, folder: bucket)
    }

    /// The address that shows a file uploaded to path in folder; it needs no sign-in.
    static func url(for path: String, folder: String = "uploads") -> URL {
        let encoded = path.addingPercentEncoding(withAllowedCharacters: unreserved) ?? path
        return URL(string: BorelConfig.storageURL.absoluteString + "/o/" + bucketName(folder) + "/" + encoded)!
    }

    /// Deletes a file the signed-in person uploaded, by the address upload returned.
    static func delete(_ url: URL) async throws {
        let text = url.absoluteString
        guard let marker = text.range(of: "/o/") else { throw BorelError(message: "That file couldn't be deleted right now, so please try again.") }
        let rest = text[marker.upperBound...].split(separator: "/", maxSplits: 1).map(String.init)
        guard rest.count == 2, let path = rest[1].removingPercentEncoding else {
            throw BorelError(message: "That file couldn't be deleted right now, so please try again.")
        }
        guard let token = await BorelAuth.shared.accessToken() else {
            throw BorelError(message: "Please sign in to delete files.")
        }
        _ = try await call("remove", ["bucket": rest[0], "paths": [path]], token: token, failure: "That file couldn't be deleted right now, so please try again.")
    }

    private static let unreserved = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")

    private static func bucketName(_ folder: String) -> String {
        let kept = folder.lowercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
        let trimmed = String(kept.drop(while: { $0 == "-" || $0 == "_" }).prefix(63))
        return trimmed.isEmpty ? "uploads" : trimmed
    }

    /// One path segment Borel accepts: letters, digits and . _ - only, starting with a letter or digit.
    private static func segment(_ raw: String) -> String {
        let kept = String(raw.map { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "." || $0 == "_" || $0 == "-") ? $0 : "-" })
        let trimmed = String(kept.drop(while: { !($0.isLetter || $0.isNumber) }).prefix(120))
        return trimmed.isEmpty ? UUID().uuidString.lowercased() : trimmed
    }

    private static func fileExtension(_ contentType: String) -> String {
        switch contentType.lowercased() {
        case "image/jpeg", "image/jpg": return ".jpg"
        case "image/png": return ".png"
        case "image/heic": return ".heic"
        case "image/gif": return ".gif"
        case "video/mp4": return ".mp4"
        case "video/quicktime": return ".mov"
        case "audio/m4a", "audio/mp4", "audio/x-m4a": return ".m4a"
        case "application/pdf": return ".pdf"
        default: return ""
        }
    }

    private static func call(_ action: String, _ body: [String: Any], token: String, failure: String) async throws -> Data {
        var req = URLRequest(url: BorelConfig.storageURL.appendingPathComponent(action))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("swift", forHTTPHeaderField: "X-Borel-Surface")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let result: (Data, URLResponse)
        do {
            result = try await URLSession.shared.data(for: req)
        } catch {
            throw BorelError(message: "Couldn't reach this app's files, so check your connection and try again.")
        }
        let (data, response) = result
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            struct Failure: Decodable { let error: String? }
            if status == 401 { throw BorelError(message: "Please sign in to do that.") }
            let said = (try? JSONDecoder().decode(Failure.self, from: data))?.error
            throw BorelError(message: said ?? failure)
        }
        return data
    }
}
