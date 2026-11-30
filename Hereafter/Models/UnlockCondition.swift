import Foundation

nonisolated enum UnlockCondition: String, Codable, CaseIterable, Identifiable, Sendable {
    /// Opens on or after a chosen date.
    case date
    /// Opens the next time you come back on a later calendar day than you buried it.
    case nextVisit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .date: "On a date"
        case .nextVisit: "Next visit"
        }
    }

    var systemImage: String {
        switch self {
        case .date: "calendar"
        case .nextVisit: "figure.walk.arrival"
        }
    }
}
