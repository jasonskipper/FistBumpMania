import Foundation

/// The playable tutorial, in order.
enum Lesson: Int, CaseIterable {
    case aim, release, punch, dodge

    var title: String {
        switch self {
        case .aim: return "1. LINE UP"
        case .release: return "2. LET GO"
        case .punch: return "3. YOUR TURN"
        case .dodge: return "4. DODGE"
        }
    }

    /// Stays on screen during the lesson.
    var coach: String {
        switch self {
        case .aim: return "Hold and drag up or down.\nMeet the red line."
        case .release: return "Line up and keep holding.\nLet go when time stops."
        case .punch: return "Now without the pause.\nLet go right as it punches!"
        case .dodge: return "Purple fists have spikes!\nMove off the line and don't let go."
        }
    }

    /// Good rounds needed to move on.
    var winsNeeded: Int { self == .aim || self == .punch ? 2 : 1 }
    /// Nobody gets stuck: after this many rounds the lesson moves on anyway.
    static let maxTries = 6

    var next: Lesson? { Lesson(rawValue: rawValue + 1) }

    /// Target heights (0...1) for the rounds of a lesson. Dodge aims at the player instead.
    func height(round: Int) -> Double {
        switch self {
        case .aim: return round % 2 == 0 ? 0.85 : 0.15
        default: return [0.6, 0.3, 0.75][round % 3]
        }
    }
}
