import SwiftUI

/// The running app's version and build, worded the same in Settings on the Mac, iPhone and iPad.
struct VersionText: View {
    private static let info = Bundle.main.infoDictionary ?? [:]
    private static let version = info["CFBundleShortVersionString"] as? String ?? ""
    private static let build = info["CFBundleVersion"] as? String ?? ""

    var body: some View {
        Text("Version \(Self.version) (\(Self.build))")
    }
}
