import SpriteKit
import UIKit

/// What each way a round can end does to the score, hearts, HUD and flow.
extension GameScene {

    // MARK: - Outcomes

    /// Where a result message goes for a hit at height `y`: above it, or below if that would cover the HUD.
    /// `line` 0 is the headline, then 1, 2 for the text under it.
    func messageY(_ y: CGFloat, line: Int = 0) -> CGFloat {
        let hudBottom = size.height - topInset(view: view, size: size) - 6 - (mode == .boss ? 165 : 90)
        let above = y + fistSize * 1.2 + 36 < hudBottom
        if above {
            return y + fistSize * [1.2, 0.75, -1.3][line]
        }
        return y - fistSize * [1.1, 1.5, 1.95][line]
    }

    func resolveBump() {
        let contact = CGPoint(x: (sim.playerX + playerHalf + sim.botX - botHalf) / 2, y: (sim.playerY + sim.botY) / 2)
        if hazard == .spike {
            effects.boom(at: contact, size: fistSize)
            damage("SPIKED!", color: UIColor(red: 0.8, green: 0.4, blue: 1, alpha: 1), at: contact)
            botWinsRound()
            finishRound(delay: 0.8)
            return
        }

        let grades = sim.grades(timingScale: powerups.isActive(.focus) ? 1.6 : 1,
                                alignScale: powerups.isActive(.giant) ? 1.35 : 1)
        let grade = grades.overall

        if grade >= .great {
            setMood(.win)
            setFoeMood(.hurt)
        }
        let oldMultiplier = state.multiplier
        let result = state.applyBump(grade, bonus: powerups.isActive(.double) ? 2 : 1)
        if result.healed { effects.popup("+1", icon: "heart", at: CGPoint(x: size.width - 60, y: size.height - 110), color: .red) }

        var notes: [String] = []
        if grades.timing <= .good { notes.append(sim.timingError > 0 ? "early" : "late") }
        if grades.alignment <= .good { notes.append(sim.alignmentError > 0 ? "too high" : "too low") }
        var detail = "+\(result.points)"
        if !notes.isEmpty { detail += "  (" + notes.joined(separator: ", ") + ")" }

        effects.boom(at: contact, size: fistSize * (grade == .perfect ? 1.6 : 1.1))
        effects.sparks(at: contact, color: grade.color)
        effects.popup(grade.title, at: CGPoint(x: size.width / 2, y: messageY(contact.y)), color: grade.color,
                      size: grade == .perfect ? 46 : 38)
        effects.popup(detail, at: CGPoint(x: size.width / 2, y: messageY(contact.y, line: 1)), color: .white, size: 20)
        grade == .perfect ? Haptics.heavy() : Haptics.medium()
        Audio.play(.bump(grade))
        effects.shake(intensity: grade == .perfect ? 12 : 6)
        if grade >= .great {
            let boost: CGFloat = state.inFever ? 1.6 : 1
            effects.shockwave(at: contact, color: grade.color, size: fistSize * (grade == .perfect ? 1.3 : 0.8) * boost)
            effects.shards(at: contact, color: state.inFever ? .orange : grade.color, count: Int((grade == .perfect ? 18 : 8) * boost))
        }
        if grade == .perfect && !Effects.calm {
            slowMoLeft = GameScene.slowMoLength
            world.speed = CGFloat(GameScene.slowMoSpeed)
        }
        if hazard == .ice {
            let shattered = grade == .perfect
            effects.popup(shattered ? "ICE SHATTERED!" : "FROZEN!", icon: "snowflake",
                          at: CGPoint(x: size.width / 2, y: messageY(contact.y, line: 2)), color: .cyan, size: 28, life: 1)
            freezeNext = !shattered
            Audio.play(.freeze)
        } else if state.multiplier > oldMultiplier {
            effects.popup("COMBO x\(state.multiplier)!", icon: "flame", at: CGPoint(x: size.width / 2, y: messageY(contact.y, line: 2)),
                          color: Grade.perfect.color, size: 28, life: 1)
            Audio.play(.comboUp)
        }

        if boss != nil {
            let dmg = grade.bossDamage
            let wasAngry = angry
            bossHP = max(0, bossHP - dmg)
            if angry && !wasAngry {
                effects.popup("ANGRY!", at: CGPoint(x: size.width / 2, y: size.height * 0.2), color: .red, size: 34, life: 1)
            }
            secondPunchNext = bossMove == .secondPunch && bossHP > 0
            if dmg > 0 {
                effects.popup("-\(dmg)", at: CGPoint(x: sim.botX, y: contact.y - fistSize * 0.7), color: .red, size: 30)
            }
            if bossHP == 0 {
                state.score += 300
                _ = state.heal()   // a breather before the next one
            }
        }
        if mode == .duel {
            if grade >= .great { duelYou += 1 } else { duelBot += 1 }
        }
        finishRound(delay: 0.75, success: grade >= .good)
    }

    func resolveTooEarly() {
        let p = CGPoint(x: (sim.playerX + sim.botX) / 2, y: (sim.playerY + sim.botY) / 2)
        effects.popup("TOO EARLY!", at: CGPoint(x: size.width / 2, y: messageY(p.y)), color: .orange, size: 34)
        effects.sparks(at: p, color: .orange)
        damage(nil, color: .orange, at: p)
        botWinsRound()
        finishRound(delay: 0.8)
    }

    func resolveOuch() {
        let p = CGPoint(x: sim.playerX + playerHalf, y: sim.playerY)
        effects.popup("OUCH!", at: CGPoint(x: size.width / 2, y: messageY(p.y)), color: .red, size: 40)
        effects.sparks(at: p, color: .red)
        damage(nil, color: .red, at: p)
        if hazard == .ice { freezeNext = true }
        effects.flash(color: .red)
        botWinsRound()
        finishRound(delay: 0.8)
    }

    func resolveMissed() {
        let msg = sim.playerY > sim.botY ? "TOO HIGH!" : "TOO LOW!"
        effects.popup(msg, at: CGPoint(x: size.width / 2, y: messageY(max(sim.playerY, sim.botY))), color: .orange, size: 28)
        damage(nil, color: .orange, at: CGPoint(x: size.width / 2, y: (sim.playerY + sim.botY) / 2))
        botWinsRound()
        finishRound(delay: 0.8)
    }

    func resolveDodge() {
        setMood(.win)
        state.applyDodge(bonus: powerups.isActive(.double) ? 2 : 1)
        effects.popup("DODGED!", at: CGPoint(x: size.width / 2, y: messageY(sim.playerY)), color: Grade.great.color, size: 42)
        effects.sparks(at: CGPoint(x: sim.playerRestX + fistSize, y: sim.playerY), color: Grade.great.color)
        Haptics.success()
        Audio.play(.dodge)
        if mode == .duel { duelYou += 1 }
        finishRound(delay: lesson == nil ? 0.6 : 1.1, success: true)   // let "DODGED!" clear before the next message
    }

    /// Takes a heart (or spends a shield).
    func damage(_ text: String?, color: UIColor, at p: CGPoint) {
        if let text { effects.popup(text, at: CGPoint(x: size.width / 2, y: messageY(p.y)), color: color, size: 36) }
        if powerups.consumeShield() {
            effects.popup("SHIELD BLOCKED!", at: CGPoint(x: size.width / 2, y: p.y + fistSize * 0.7), color: .cyan, size: 24)
            Haptics.medium()
        } else {
            state.applyDamage()
            setMood(.hurt)
            Haptics.error()
            Audio.play(.hurt)
        }
        effects.shake(intensity: 10)
    }

    func botWinsRound() { if mode == .duel { duelBot += 1 } }

    /// `success` only matters in the tutorial.
    func finishRound(delay: TimeInterval, success: Bool = false) {
        powerups.endRound()
        decoyFist.isHidden = true
        decoyLine.isHidden = true
        botFist.alpha = 1
        roundsPlayed += 1
        var delay = delay
        if lesson == nil, state.endRound() {
            effects.popup("FEVER!", icon: "flame", at: CGPoint(x: size.width / 2, y: size.height * 0.2), color: .orange, size: 42, life: 1.4)
            Audio.play(.fever)
            Haptics.heavy()
            delay += 0.4
        }
        orb?.expire()
        orb = nil
        guideLine.run(.fadeOut(withDuration: 0.25))
        duelRounds += 1
        roundIndex += 1

        nextStep = .round
        if lesson != nil {
            finishLessonRound(success: success)
            timer = delay
            setPhase(.resolved)
            refreshHUD()
            return
        }
        switch mode {
        case .endless, .daily:
            if state.health <= 0 { nextStep = .over(title: "GAME OVER", won: false) }
        case .boss:
            if state.health <= 0 {
                nextStep = .over(title: "GAME OVER", won: false)
            } else if bossHP <= 0 {
                nextStep = bossIndex >= Campaign.bosses.count - 1
                    ? .over(title: "YOU WIN!", won: true)
                    : .nextBoss
            }
        case .duel:
            if duelYou >= 3 { nextStep = .over(title: "YOU WIN!", won: true) }
            else if duelBot >= 3 { nextStep = .over(title: "YOU LOSE", won: false) }
        }
        timer = delay
        setPhase(.resolved)
        refreshHUD()
    }

    func advance() {
        switch nextStep {
        case .round:
            beginRound()
        case .nextLesson:
            advanceLesson()
        case .nextBoss:
            bossIndex += 1
            bossHP = Campaign.bosses[bossIndex].hp
            Store.bossReached = max(Store.bossReached, bossIndex)
            introduceBoss()
        case .over(let title, let won):
            endGame(title: title, color: won ? Grade.perfect.color : .red, won: won)
        }
    }

    func endGame(title: String, color: UIColor, won: Bool) {
        Audio.play(won ? .win : .gameOver)
        // Retry the boss that beat you; after a win, start over.
        if mode == .boss { startBoss = won ? 0 : bossIndex }
        let newBest = Store.submit(score: state.score, mode: mode)
        let coins = Wallet.reward(score: state.score)
        Store.wallet.earn(coins)
        setPhase(.gameOver)
        // Results get the middle of the screen to themselves.
        playerFist.isHidden = true
        botFist.isHidden = true
        showcase.texture = Art.playerFist(Store.wallet.selected, won || newBest ? .win : .hurt)
        showcase.isHidden = false
        bannerLabel.position.y = size.height * 0.62
        subLabel.position.y = size.height * 0.62 - 45
        bannerLabel.setCentered(title, size: 44, color: color)
        bannerLabel.alpha = 1
        let summary = "Score: \(state.score)\nBest: \(Store.best(mode))" + (newBest ? "\nNEW BEST!" : "") + (coins > 0 ? "\n+\(coins) coin\(coins == 1 ? "" : "s")" : "")
        subLabel.setCentered(summary, size: 19, color: UIColor(white: 1, alpha: 0.85))
        subLabel.alpha = 1
        hintLabel.text = "TAP TO TRY AGAIN"
        Effects.pulse(hintLabel)
        refreshHUD()
    }

    private func showFeverGlow(_ on: Bool) {
        guard on != (feverGlow.alpha > 0) else { return }
        feverGlow.removeAllActions()
        feverGlow.alpha = on ? 0.8 : 0
        Audio.hurryMusic(on)
        if on && !Effects.calm {
            feverGlow.run(.repeatForever(.sequence([.fadeAlpha(to: 0.4, duration: 0.35), .fadeAlpha(to: 0.9, duration: 0.35)])))
        }
    }

    func refreshHUD() {
        var m = HUDModel()
        m.visible = phase != .intro
        m.teaching = lesson != nil
        m.score = state.score
        m.combo = state.combo
        m.multiplier = state.multiplier
        m.level = level
        m.health = state.health
        m.showHealth = mode != .duel
        m.powerups = powerups.list
        m.feverLeft = state.feverLeft
        m.feverMeter = state.feverMeter
        showFeverGlow(state.inFever && phase != .gameOver)
        if let b = boss {
            m.bossName = "BOSS \(bossIndex + 1): \(b.name)"
            m.bossFraction = CGFloat(bossHP) / CGFloat(b.hp)
        }
        if mode == .duel { m.duel = (duelYou, duelBot) }
        hud.refresh(m)
    }
}
