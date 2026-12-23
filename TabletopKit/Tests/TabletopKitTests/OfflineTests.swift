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
