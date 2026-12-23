import Foundation

/// Whether this error means the device has no internet (B-123). Timeouts, unknown hosts and lost
/// connections can be the server's fault, so they do not count.
public func isDeviceOffline(_ error: any Error) -> Bool {
    switch (error as? URLError)?.code {
    case .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff: true
    default: false
    }
}
