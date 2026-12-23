import Foundation
import Testing
@testable import TabletopKit

/// A fake GitHub that answers by the token in the request, so tests running side by side never share state.
final class FakeGitHub: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let token = request.value(forHTTPHeaderField: "Authorization")?.replacingOccurrences(of: "Bearer ", with: "") ?? ""
        let path = request.url?.path ?? ""
        func answer(_ status: Int, _ body: String, headers: [String: String] = [:]) {
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: headers)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(body.utf8))
            client?.urlProtocolDidFinishLoading(self)
        }
        let repos = #"[{"name":"tabletop","owner":{"login":"someone"}}]"#
        switch (token, path) {
        case ("tok-offline", _):
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
        case ("tok-invalid", _):
            answer(401, #"{"message":"Bad credentials"}"#)
        case ("tok-classic-public", "/user"):
            answer(200, #"{"login":"someone"}"#, headers: ["X-OAuth-Scopes": "public_repo, read:org"])
        case ("tok-sso", "/user/repos"):
            answer(403, #"{"message":"Resource protected by organization SAML enforcement. You must grant your Personal Access token access to this organization."}"#)
        case ("tok-fine-grained-empty", "/user/repos"):
            answer(200, "[]")
        case (_, "/user"):
            answer(200, #"{"login":"someone"}"#, headers: token.hasPrefix("tok-classic") ? ["X-OAuth-Scopes": "repo, workflow"] : [:])
        case (_, "/user/repos"):
            answer(200, repos)
        default:
            answer(404, #"{"message":"Not Found"}"#)
        }
    }
}

@Suite struct TokenCheckTests {
    func check(_ token: String) async -> TokenCheck {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [FakeGitHub.self]
        var client = GitHubClient(token: token)
        client.session = URLSession(configuration: config)
        return await client.checkToken()
    }

    @Test func classicTokenWithRepoScopeIsValid() async {
        #expect(await check("tok-classic-repo") == .valid(login: "someone", repos: [RepoRef(owner: "someone", name: "tabletop")]))
    }

    @Test func rejectedTokenIsInvalid() async {
        #expect(await check("tok-invalid") == .invalid)
    }

    @Test func classicTokenWithoutRepoScopeIsInsufficient() async {
        #expect(await check("tok-classic-public") == .insufficient(.repoScope))
    }

    @Test func tokenReachingNoRepoIsInsufficient() async {
        #expect(await check("tok-fine-grained-empty") == .insufficient(.repoAccess))
    }

    @Test func organisationSingleSignOnIsInsufficient() async {
        #expect(await check("tok-sso") == .insufficient(.organisation))
    }

    @Test func noConnectionIsOffline() async {
        #expect(await check("tok-offline") == .offline)
    }

    /// B-086: only a token the service turned down is emptied from the field, not one it never judged.
    @Test func onlyARefusalRefusesTheToken() {
        #expect(TokenCheck.invalid.refusesToken)
        #expect(TokenCheck.insufficient(.repoAccess).refusesToken)
        #expect(!TokenCheck.offline.refusesToken)
        #expect(!TokenCheck.failed(.rateLimited).refusesToken)
        #expect(!TokenCheck.valid(login: "octocat", repos: []).refusesToken)
    }

    @Test func outcomesNeverCarryTheToken() async {
        for token in ["tok-classic-repo", "tok-invalid", "tok-classic-public", "tok-sso", "tok-offline"] {
            #expect(!String(describing: await check(token)).contains(token))
        }
    }
}
