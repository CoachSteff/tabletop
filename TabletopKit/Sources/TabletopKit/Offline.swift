import Foundation

/// Whether this error means the device has no internet (B-123). Timeouts, unknown hosts and lost
/// connections can be the server's fault, so they do not count.
public func isDeviceOffline(_ error: any Error) -> Bool {
    switch (error as? URLError)?.code {
    case .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff: true
    default: false
    }
}

/// Whether this error means the service could not be reached (B-165): no answer in time, no such host,
/// no connection or one that dropped. The device itself being offline is `isDeviceOffline`.
public func isServiceUnreachable(_ error: any Error) -> Bool {
    switch (error as? URLError)?.code {
    case .timedOut, .cannotFindHost, .dnsLookupFailed, .cannotConnectToHost, .networkConnectionLost: true
    default: false
    }
}
