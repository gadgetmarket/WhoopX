import Foundation
import SwiftData

@Model
final class Workout {
    var kind: String
    var start: Date
    var end: Date

    init(kind: String, start: Date, end: Date) {
        self.kind = kind
        self.start = start
        self.end = end
    }

    var duration: TimeInterval { end.timeIntervalSince(start) }

    static let kinds = ["Run", "Ride", "Strength", "Walk", "Yoga", "HIIT"]
}
