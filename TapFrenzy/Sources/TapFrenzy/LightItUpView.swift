import Combine
import SwiftUI

private struct LightLevel {
    let number: Int
    let duration: TimeInterval
    let cardCount: Int
    let litWindow: TimeInterval
}

private enum LightRoundPhase: Equatable {
    case idle
    case playing
    case over
}

private enum LightEndReason: Equatable {
    case time
    case lives
}

private enum TapFeedback: Equatable {
    case correct
    case incorrect
    case missed
}

struct LightItUpView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("lightItUpHighScore") private var highScore = 0
    @AppStorage("totalGamesPlayed") private var totalGamesPlayed = 0

    @State private var phase: LightRoundPhase = .idle
    @State private var endReason: LightEndReason = .time
    @State private var score = 0
    @State private var lives = 3
    @State private var levelIndex = 0
    @State private var highestLevel = 1
    @State private var timeRemaining: TimeInterval = 30
    @State private var roundDeadline: Date?
    @State private var litStartedAt: Date?
    @State private var litCard: Int?
    @State private var feedback: TapFeedback?
    @State private var feedbackCard: Int?
    @State private var feedbackUntil: Date?
    @State private var setPersonalBest = false

    private let clock = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    // Add later level entries here; each defines its duration, grid size, and lit window.
    private let levels = [
        LightLevel(number: 1, duration: 10, cardCount: 3, litWindow: 1.2),
        LightLevel(number: 2, duration: 10, cardCount: 4, litWindow: 0.9),
        LightLevel(number: 3, duration: 10, cardCount: 6, litWindow: 0.7)
    ]

    private var roundDuration: TimeInterval {
        levels.reduce(0) { $0 + $1.duration }
    }

    private var currentLevel: LightLevel {
        levels[min(levelIndex, levels.count - 1)]
    }

    private var levelProgress: TimeInterval {
        let elapsed = roundDuration - timeRemaining
        let levelStart = levels.prefix(levelIndex).reduce(0) { $0 + $1.duration }
        return min(1, max(0, (elapsed - levelStart) / currentLevel.duration))
    }

    var body: some View {
        ZStack {
            ArcadeBackdrop()
            ScrollView {
                VStack(spacing: 20) {
                    ArcadeHeader(title: "Light It Up", tint: ArcadePalette.cyan) {
                        dismiss()
                    }

                    if phase == .over {
                        resultContent
                    } else {
                        gameContent
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 16)
                .padding(.bottom, 30)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onReceive(clock) { now in
            updateGame(now)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active { updateGame(Date()) }
        }
        .onDisappear {
            if phase == .playing {
                resetRound()
            }
        }
    }

    private var gameContent: some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                metric(label: "SCORE", value: "\(score)", tint: .white)
                metric(label: "LEVEL", value: "L\(currentLevel.number)", tint: ArcadePalette.cyan)
                metric(label: "TIME", value: "\(max(0, Int(ceil(timeRemaining))))s", tint: timeRemaining <= 5 ? ArcadePalette.coral : ArcadePalette.cyan)
            }

            ArcadePanel {
                VStack(spacing: 10) {
                    HStack {
                        Label("LIVES", systemImage: "heart.fill")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .tracking(1)
                            .foregroundStyle(ArcadePalette.muted)
                        Spacer()
                        HStack(spacing: 5) {
                            ForEach(0..<3, id: \.self) { index in
                                Image(systemName: index < lives ? "heart.fill" : "heart")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(index < lives ? ArcadePalette.coral : ArcadePalette.muted.opacity(0.5))
                                    .accessibilityHidden(true)
                            }
                        }
                        .accessibilityLabel("\(lives) lives remaining")
                    }

                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.08))
                            Capsule()
                                .fill(LinearGradient(colors: [ArcadePalette.cyan, ArcadePalette.violet], startPoint: .leading, endPoint: .trailing))
                                .frame(width: geometry.size.width * levelProgress)
                                .animation(reduceMotion ? nil : .linear(duration: 0.12), value: levelProgress)
                        }
                    }
                    .frame(height: 6)

                }
            }

            VStack(spacing: 13) {
                HStack {
                    Text(statusMessage)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(ArcadePalette.muted)
                    Spacer()
                    Image(systemName: feedbackSymbol)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(feedbackColor)
                        .frame(width: 38, height: 38)
                        .background(feedbackColor.opacity(0.1), in: Circle())
                        .accessibilityHidden(true)
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(0..<currentLevel.cardCount, id: \.self) { index in
                        LightCardView(
                            isLit: phase == .playing && litCard == index,
                            isIncorrect: feedback == .incorrect && feedbackCard == index,
                            isMissed: feedback == .missed && feedbackCard == index
                        ) {
                            handleCardTap(index)
                        }
                    }
                }
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: currentLevel.cardCount)
            }

            HStack(spacing: 8) {
                Image(systemName: "trophy.fill").foregroundStyle(ArcadePalette.cyan)
                Text("BEST").foregroundStyle(ArcadePalette.muted)
                Spacer()
                Text("\(highScore)")
                    .font(.system(size: 15, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
            }
            .font(.system(size: 10, weight: .heavy, design: .rounded))
            .tracking(0.8)
            .padding(.horizontal, 4)
        }
    }

    private var resultContent: some View {
        VStack(spacing: 18) {
            VStack(spacing: 10) {
                Image(systemName: setPersonalBest ? "trophy.fill" : "sparkles")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(ArcadePalette.cyan)
                    .frame(width: 72, height: 72)
                    .background(ArcadePalette.cyan.opacity(0.12), in: Circle())
                Text(setPersonalBest ? "New best!" : (endReason == .time ? "Time's up" : "Out of lives"))
                    .font(.system(size: 29, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
            .padding(.top, 12)

            HStack(spacing: 10) {
                resultTile(label: "SCORE", value: "\(score)", tint: ArcadePalette.cyan)
                resultTile(label: "BEST", value: "\(highScore)", tint: ArcadePalette.lime)
                resultTile(label: "LEVEL", value: "L\(highestLevel)", tint: ArcadePalette.violet)
            }

            ArcadeActionButton(title: "Play Again", symbol: "arrow.clockwise", tint: ArcadePalette.cyan) {
                resetRound()
            }
            ArcadeActionButton(title: "Home", symbol: "house.fill", tint: ArcadePalette.cyan, prominent: false) {
                dismiss()
            }
        }
        .padding(.top, 18)
    }

    private var statusMessage: String {
        guard phase == .playing else { return "Tap a tile to begin." }
        switch feedback {
        case .correct: return "Good hit."
        case .incorrect: return "Wrong tile — one life lost."
        case .missed: return "Too slow — one life lost."
        case nil: return "Tap the lit tile."
        }
    }

    private var feedbackSymbol: String {
        switch feedback {
        case .correct: return "checkmark"
        case .incorrect: return "xmark"
        case .missed: return "clock"
        case nil: return "sparkle"
        }
    }

    private var feedbackColor: Color {
        switch feedback {
        case .correct: return ArcadePalette.lime
        case .incorrect, .missed: return ArcadePalette.coral
        case nil: return ArcadePalette.cyan
        }
    }

    private func metric(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .tracking(1.1)
                .foregroundStyle(ArcadePalette.muted)
            Text(value)
                .font(.system(size: 23, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 13)
        .padding(.vertical, 12)
        .background(ArcadePalette.panel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.white.opacity(0.06), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }

    private func resultTile(label: String, value: String, tint: Color) -> some View {
        VStack(spacing: 7) {
            Text(label)
                .font(.system(size: 8, weight: .heavy, design: .rounded))
                .tracking(0.4)
                .foregroundStyle(ArcadePalette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            Text(value)
                .font(.system(size: 24, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 17)
        .background(ArcadePalette.panel, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
    }

    private func startRound(at now: Date) {
        score = 0
        lives = 3
        levelIndex = 0
        highestLevel = 1
        timeRemaining = roundDuration
        roundDeadline = now.addingTimeInterval(roundDuration)
        litStartedAt = now
        litCard = Int.random(in: 0..<levels[0].cardCount)
        feedback = nil
        feedbackCard = nil
        feedbackUntil = nil
        phase = .playing
    }

    private func handleCardTap(_ index: Int) {
        let now = Date()
        if phase == .idle {
            startRound(at: now)
            return
        }

        updateGame(now)
        guard phase == .playing, let activeCard = litCard else { return }

        if index == activeCard {
            score += 1
            setFeedback(.correct, card: index, until: now.addingTimeInterval(0.4))
            advanceTarget(excluding: index, at: now)
        } else {
            lives -= 1
            setFeedback(.incorrect, card: index, until: now.addingTimeInterval(0.5))
            if lives == 0 {
                finishRound(reason: .lives)
            } else {
                advanceTarget(excluding: activeCard, andAlso: index, at: now)
            }
        }
    }

    private func updateGame(_ now: Date) {
        guard phase == .playing, let deadline = roundDeadline, let activeSince = litStartedAt else { return }
        if let feedbackUntil, now >= feedbackUntil {
            feedback = nil
            feedbackCard = nil
            self.feedbackUntil = nil
        }

        let remaining = deadline.timeIntervalSince(now)
        timeRemaining = max(0, remaining)
        guard remaining > 0 else {
            finishRound(reason: .time)
            return
        }

        let elapsed = roundDuration - remaining
        let nextLevelIndex = levelIndex(forElapsed: elapsed)
        if nextLevelIndex != levelIndex {
            levelIndex = nextLevelIndex
            highestLevel = max(highestLevel, levels[nextLevelIndex].number)
            advanceTarget(excluding: litCard, at: now)
            return
        }

        if now.timeIntervalSince(activeSince) >= currentLevel.litWindow {
            lives -= 1
            setFeedback(.missed, card: litCard, until: now.addingTimeInterval(0.5))
            if lives == 0 {
                finishRound(reason: .lives)
            } else {
                advanceTarget(excluding: litCard, at: now)
            }
        }
    }

    private func levelIndex(forElapsed elapsed: TimeInterval) -> Int {
        var elapsedThroughLevels: TimeInterval = 0
        for (index, level) in levels.enumerated() {
            elapsedThroughLevels += level.duration
            if elapsed < elapsedThroughLevels { return index }
        }
        return levels.count - 1
    }

    private func advanceTarget(excluding previousCard: Int?, andAlso anotherCard: Int? = nil, at now: Date) {
        let availableCards = Array(0..<currentLevel.cardCount)
        let alternatives = availableCards.filter { $0 != previousCard && $0 != anotherCard }
        let withoutPrevious = availableCards.filter { $0 != previousCard }
        let choices = alternatives.isEmpty ? (withoutPrevious.isEmpty ? availableCards : withoutPrevious) : alternatives
        litCard = choices.randomElement()
        litStartedAt = now
    }

    private func setFeedback(_ newFeedback: TapFeedback, card: Int?, until: Date) {
        feedback = newFeedback
        feedbackCard = card
        feedbackUntil = until
    }

    private func finishRound(reason: LightEndReason) {
        guard phase == .playing else { return }
        endReason = reason
        setPersonalBest = score > highScore
        phase = .over
        highScore = max(highScore, score)
        totalGamesPlayed += 1
    }

    private func resetRound() {
        phase = .idle
        score = 0
        lives = 3
        levelIndex = 0
        highestLevel = 1
        timeRemaining = roundDuration
        roundDeadline = nil
        litStartedAt = nil
        litCard = nil
        feedback = nil
        feedbackCard = nil
        feedbackUntil = nil
        setPersonalBest = false
    }
}

private struct LightCardView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isLit: Bool
    let isIncorrect: Bool
    let isMissed: Bool
    let action: () -> Void

    private var isError: Bool { isIncorrect || isMissed }

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(isLit ? ArcadePalette.cyan : ArcadePalette.panel)
                    .overlay {
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .stroke(
                                isError ? ArcadePalette.coral.opacity(0.9) : (isLit ? .white.opacity(0.7) : ArcadePalette.cyan.opacity(0.17)),
                                lineWidth: isLit || isError ? 1.5 : 1
                            )
                    }
                    .shadow(color: isLit ? ArcadePalette.cyan.opacity(0.3) : .clear, radius: 15, y: 5)

                if isLit {
                    VStack(spacing: 5) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 21, weight: .black))
                        Text("TAP!")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .tracking(1.1)
                    }
                    .foregroundStyle(ArcadePalette.ink)
                    .transition(reduceMotion ? .identity : .scale.combined(with: .opacity))
                } else if isError {
                    VStack(spacing: 5) {
                        Image(systemName: isIncorrect ? "xmark" : "clock")
                            .font(.system(size: 17, weight: .heavy))
                        Text(isIncorrect ? "MISS" : "LATE")
                            .font(.system(size: 9, weight: .black, design: .rounded))
                            .tracking(1)
                    }
                    .foregroundStyle(ArcadePalette.coral)
                } else {
                    Circle()
                        .fill(ArcadePalette.cyan.opacity(0.11))
                        .frame(width: 9, height: 9)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 94)
            .contentShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
            .scaleEffect(isLit && !reduceMotion ? 1.025 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: isLit)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: isError)
        }
        .buttonStyle(ArcadePressStyle())
        .accessibilityLabel(isLit ? "Lit tile, tap now" : (isError ? "Incorrect tile" : "Unlit tile"))
    }
}
