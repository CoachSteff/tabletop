import Foundation
import Testing
@testable import TabletopKit

@Test(arguments: [URLError.Code.notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff])
func codesThatMeanThisDeviceIsOffline(code: URLError.Code) {
    #expect(isDeviceOffline(URLError(code)))
    #expect(isDeviceOffline(NSError(domain: NSURLErrorDomain, code: code.rawValue)))
}

@Test(arguments: [URLError.Code.timedOut, .cannotFindHost, .cannotConnectToHost, .networkConnectionLost, .dnsLookupFailed, .secureConnectionFailed])
func codesThatCanBeTheServersFault(code: URLError.Code) {
    #expect(!isDeviceOffline(URLError(code)))
}

@Test func otherErrorsAreNotOffline() {
    #expect(!isDeviceOffline(RepoError.notFound))
    #expect(!isDeviceOffline(CancellationError()))
    // The same number in another domain is something else.
    #expect(!isDeviceOffline(NSError(domain: "other", code: URLError.Code.notConnectedToInternet.rawValue)))
}

@Test(arguments: [URLError.Code.timedOut, .cannotFindHost, .dnsLookupFailed, .cannotConnectToHost, .networkConnectionLost])
func codesThatMeanTheServiceIsUnreachable(code: URLError.Code) {
    #expect(isServiceUnreachable(URLError(code)))
    #expect(isServiceUnreachable(NSError(domain: NSURLErrorDomain, code: code.rawValue)))
}

@Test(arguments: [URLError.Code.notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff,
                  .secureConnectionFailed, .cancelled, .badServerResponse])
func otherURLErrorsDoNotMeanTheServiceIsUnreachable(code: URLError.Code) {
    #expect(!isServiceUnreachable(URLError(code)))
}

@Test func otherErrorsDoNotMeanTheServiceIsUnreachable() {
    #expect(!isServiceUnreachable(RepoError.notFound))
    #expect(!isServiceUnreachable(CancellationError()))
    #expect(!isServiceUnreachable(NSError(domain: "other", code: URLError.Code.timedOut.rawValue)))
}
