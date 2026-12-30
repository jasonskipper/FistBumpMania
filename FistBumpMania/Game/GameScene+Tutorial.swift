import SpriteKit
import UIKit

/// The playable tutorial: a few slow rounds with no score or hearts, then the real game.
extension GameScene {
    static let skipName = "skipTutorial"

    func startLesson(_ l: Lesson) {
        lesson = l
        lessonRound = 0
        lessonWins = 0
        showCoach(l)
        coachLabel.alpha = 1
        skipButton.isHidden = false
        beginRound()
    }

    private func showCoach(_ l: Lesson) {
        coachLabel.setCentered(l.title + "\n" + l.coach, size: 20, color: .white)
    }

    /// Fixed, slow rounds.
    func lessonPlan(_ l: Lesson) -> RoundPlan {
        let height = l == .dodge ? Double((sim.playerY - laneMin) / (laneMax - laneMin)) : l.height(round: lessonRound)
        return RoundPlan.lesson(height: min(max(height, 0), 1))
    }

    /// The aiming lesson has no punches: just hold your fist on the line.
    func beginAimPractice() {
        sim.botY = laneMin + (laneMax - laneMin) * CGFloat(plan.height)
        drawGuideLine()
        guideLine.alpha = 0.7
        aimHeld = 0
        setPhase(.practice)
    }

    func updateAimPractice(_ dt: Double) {
        let onLine = aiming && abs(sim.alignmentError) < Grading.alignWindows[0]
        aimHeld = onLine ? aimHeld + dt : 0
        playerFist.setScale(onLine ? 1.12 : 1)
        guard aimHeld > 0.4 else { return }
        playerFist.setScale(1)
        effects.popup("NICE!", at: CGPoint(x: size.width / 2, y: messageY(sim.playerY)), color: Grade.perfect.color, size: 36)
        Audio.play(.pickup)
        Haptics.success()
        finishRound(delay: 0.5, success: true)
    }

    /// Time stops at the exact moment to punch.
    func holdForRelease() {
        setPhase(.hold)
        // Stays up for as long as the game waits.
        coachLabel.setCentered("NOW!\nLET GO!", size: 32, color: Grade.perfect.color)
        Haptics.medium()
        Audio.play(.tap)
    }

    func releaseFromHold() {
        if let lesson { showCoach(lesson) }
        sim.botLaunched = true
        setPhase(.flying)
        launchPlayer()
    }

    func finishLessonRound(success: Bool) {
        guard let l = lesson else { return }
        state = GameState()
        duelYou = 0
        duelBot = 0
        lessonRound += 1
        if success { lessonWins += 1 }
        let done = lessonWins >= l.winsNeeded || lessonRound >= Lesson.maxTries
        nextStep = done ? .nextLesson : .round
    }

    func advanceLesson() {
        if let next = lesson?.next {
            startLesson(next)
        } else {
            endTutorial()
            startsAfterBanner = true
            showRoundBanner("YOU'RE READY!", note: "Now for real. Good luck!", duration: 1.8)
        }
    }

    func skipTutorial() {
        endTutorial()
        startGame()
    }

    private func endTutorial() {
        Store.tutorialDone = true
        Store.seenTips.insert(Hazard.spike.rawValue)
        teaching = false
        lesson = nil
        aiming = false
        playerFist.setScale(1)
        coachLabel.alpha = 0
        skipButton.isHidden = true
    }
}
