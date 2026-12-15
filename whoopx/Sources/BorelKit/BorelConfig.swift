// Written by Borel. Do not edit: Borel rewrites this file on every build.
import Foundation

/// This app's public cloud addresses. None of them is a credential: every row
/// they reach is decided by row-level security with the signed-in person's token.
enum BorelConfig {
    static let dataApiURL = URL(string: "https://api.borel.one/api/proxy/YSKR-9VWnVbBAfGgBu1vPdl7QFnEZKeW/db")!
    static let authURL = URL(string: "https://api.borel.one/api/proxy/YSKR-9VWnVbBAfGgBu1vPdl7QFnEZKeW/auth")!
    static let aiURL = URL(string: "https://api.borel.one/api/proxy/YSKR-9VWnVbBAfGgBu1vPdl7QFnEZKeW/ai")!
    static let storageURL = URL(string: "https://api.borel.one/api/proxy/YSKR-9VWnVbBAfGgBu1vPdl7QFnEZKeW/storage")!
    static let accountURL = URL(string: "https://api.borel.one/api/proxy/YSKR-9VWnVbBAfGgBu1vPdl7QFnEZKeW/account")!
    static let keysURL = URL(string: "https://api.borel.one/api/proxy/YSKR-9VWnVbBAfGgBu1vPdl7QFnEZKeW/keys")!
    static let moderationURL = URL(string: "https://api.borel.one/api/proxy/YSKR-9VWnVbBAfGgBu1vPdl7QFnEZKeW/moderation")!
    /// The maker of the model BorelAI's answers come from, named when BorelAI asks first.
    static let aiMaker = "Qwen by Alibaba"
    /// Who makes each of Borel's own models, by id, and the company behind each AI catalogue provider.
    static let aiMakers: [String: String] = ["claude-haiku-4-5": "Claude by Anthropic", "claude-sonnet-5": "Claude by Anthropic", "gemini-3-flash": "Gemini by Google", "gpt-5-mini": "GPT-5 by OpenAI", "gpt-5-nano": "GPT-5 by OpenAI", "gpt-oss-120b": "gpt-oss by OpenAI", "gpt-oss-20b": "gpt-oss by OpenAI", "llama-4-maverick": "Llama by Meta", "qwen3-next-80b-a3b-instruct": "Qwen by Alibaba"]
    static let aiCompanies: [String: String] = ["alibaba": "Alibaba", "anthropic": "Anthropic", "google": "Google", "meta": "Meta", "openai": "OpenAI"]
    /// Who makes the pictures BorelAI.image draws.
    static let imageMaker = "OpenAI"
    /// Whether Borel's AI Gateway answers catalogue models, read when this build was made.
    static let aiGateway = true
    /// Whether this app can email a password reset code, read when this build was made: BorelForgotPasswordButton
    /// shows nothing without it.
    static let passwordReset = false
}

/// One plain sentence a person can read, for every failure BorelKit reports.
struct BorelError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
