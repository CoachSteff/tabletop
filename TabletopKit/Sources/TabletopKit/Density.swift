import Foundation

/// How tightly the lists are packed: padding, spacing and row height, never font size.
public enum Density: String, CaseIterable, Identifiable, Sendable {
    case compact, normal, spacious

    public static let `default` = Density.normal

    /// The stored value read back, with anything unknown falling back to Normal.
    public init(stored: String?) {
        self = stored.flatMap(Density.init(rawValue:)) ?? .default
    }

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .compact: "Compact"
        case .normal: "Normal"
        case .spacious: "Spacious"
        }
    }

    /// Vertical padding inside a list row. Normal is what the rows always had.
    public var rowPadding: Double {
        switch self {
        case .compact: 0
        case .normal: 2
        case .spacious: 10
        }
    }

    /// Spacing between the lines of one row.
    public var rowSpacing: Double {
        switch self {
        case .compact: 2
        case .normal: 4
        case .spacious: 6
        }
    }

    /// Minimum height of a list row. Normal matches the system default on iPhone.
    public var minRowHeight: Double {
        switch self {
        case .compact: 32
        case .normal: 44
        case .spacious: 56
        }
    }

    /// Vertical padding around a repo row in the Mac sidebar, where the system row is tight.
    public var macSidebarRowPadding: Double {
        switch self {
        case .compact: 2
        case .normal: 6
        case .spacious: 10
        }
    }

    /// Extra space above a section header on the Mac, so groups stand further apart than rows.
    public var sectionGap: Double {
        switch self {
        case .compact: 8
        case .normal: 14
        case .spacious: 20
        }
    }

    /// How many lines a row's secondary text may take; Compact keeps it to one.
    public var secondaryLineLimit: Int {
        self == .compact ? 1 : 2
    }
}
