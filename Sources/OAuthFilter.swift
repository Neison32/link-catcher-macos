import Foundation

/// Conservative, whitelist-based OAuth URL matcher.
/// A URL is considered "OAuth-like" if:
///   - Its host matches a known OAuth provider, OR
///   - Its path contains an OAuth-related segment AND the query contains both `client_id=` and `redirect_uri=`
enum OAuthFilter {

    // MARK: - Known OAuth Hosts

    private static let oauthHosts: [String] = [
        "accounts.google.com",
        "oauth2.googleapis.com",
        "login.microsoftonline.com",
        "login.live.com",
        "github.com",
        "appleid.apple.com",
        "accounts.spotify.com",
        "discord.com",
        "slack.com",
        "id.twitch.tv",
        "www.facebook.com",
        "www.dropbox.com",
        "api.twitter.com",
        "twitter.com",
        "x.com",
    ]

    // MARK: - OAuth Path Segments

    private static let oauthPathSegments: [String] = [
        "/o/oauth2/",
        "/oauth2/",
        "/oauth/",
        "/authorize",
        "/auth",
        "/login/oauth",
        "/connect/authorize",
    ]

    // MARK: - Public API

    /// Returns `true` if the URL looks like an OAuth/authorization flow URL.
    static func matches(url: URL) -> Bool {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return false
        }

        // 1) Check host against known OAuth providers
        if let host = components.host?.lowercased() {
            for knownHost in oauthHosts {
                if host == knownHost || host.hasSuffix("." + knownHost) {
                    // For github.com, also require an OAuth-related path
                    if knownHost == "github.com" {
                        let path = components.path.lowercased()
                        if path.hasPrefix("/login/oauth") || path.hasPrefix("/oauth") {
                            return true
                        }
                        // Regular github.com page → not OAuth
                        continue
                    }
                    return true
                }
            }
        }

        // 2) Check path + query heuristics
        let path = components.path.lowercased()
        let query = components.query?.lowercased() ?? ""

        let pathLooksOAuth = oauthPathSegments.contains { path.contains($0) }
        let queryHasClientId = query.contains("client_id=")
        let queryHasRedirect = query.contains("redirect_uri=")

        if pathLooksOAuth && queryHasClientId && queryHasRedirect {
            return true
        }

        // 3) Fallback: query alone with both markers (some providers use non-standard paths)
        if queryHasClientId && queryHasRedirect && (query.contains("response_type=") || query.contains("scope=")) {
            return true
        }

        return false
    }
}
