import Foundation

extension TimeInterval {
    var clockString: String {
        let total = Int(max(0, self))
        return String(format: "%02d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }

    var minutesString: String {
        "\(Int(max(0, self) / 60))"
    }
}
