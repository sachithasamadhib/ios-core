import Combine
import SwiftUI

private enum TapRoundPhase: Equatable {
    case idle
    case playing
    case over
}

struct TapFrenzyView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("highScore") private var highScore = 0
    @AppStorage("totalGamesPlayed") private var totalGamesPlayed = 0

    @State private var phase: TapRoundPhase = .idle
    @State private var score = 0
    @State private var timeRemaining: TimeInterval = 10
    @State private var lastTapAt: Date?
    @State private var multiplier = 1
    @State private var tapsThisRound = 0
    @State private var roundDeadline: Date?
    @State private var pulse = false
    @State private var setPersonalBest = false

    private let clock = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    private var buttonSize: CGFloat {
        max(102, 194 - CGFloat(tapsThisRound) * 3.2)
    }

    var body: some View {
        ZStack {
            ArcadeBackdrop()
            ScrollView {
                VStack(spacing: 24) {
                    ArcadeHeader(title: "Tap Frenzy", tint: ArcadePalette.lime) {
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
            updateTimer(now)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active { updateTimer(Date()) }
        }
        .onDisappear {
            if phase == .playing {
                resetRound()
            }
        }
    }

    private var gameContent: some View {
        VStack(spacing: 20) {
            HStack(spacing: 12) {
                scoreCard
                timeCard
            }

            ArcadePanel {
                VStack(spacing: 13) {
                    HStack {
                        Text(phase == .idle ? "10-SECOND ROUND" : "TIME IS RUNNING")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .tracking(1.3)
                            .foregroundStyle(ArcadePalette.muted)
                        Spacer()
                        if multiplier > 1 {
                            Text("×\(multiplier)")
                                .font(.system(size: 10, weight: .heavy, design: .rounded))
                                .tracking(0.7)
                                .foregroundStyle(ArcadePalette.ink)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(ArcadePalette.lime, in: Capsule())
                                .transition(.scale.combined(with: .opacity))
                        }
                    }

                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.08))
                            Capsule()
                                .fill(LinearGradient(colors: [ArcadePalette.lime, ArcadePalette.cyan], startPoint: .leading, endPoint: .trailing))
                                .frame(width: geometry.size.width * max(0, min(1, timeRemaining / 10)))
                                .animation(reduceMotion ? nil : .linear(duration: 0.12), value: timeRemaining)
                        }
                    }
                    .frame(height: 7)
                }
            }

            VStack(spacing: 12) {
                Button(action: handleTap) {
                    ZStack {
                        Circle()
                            .fill(ArcadePalette.lime.opacity(0.08))
                            .frame(width: buttonSize + 34, height: buttonSize + 34)
                        Circle()
                            .stroke(ArcadePalette.lime.opacity(0.2), lineWidth: 1)
                            .frame(width: buttonSize + 18, height: buttonSize + 18)
                        Circle()
                            .fill(LinearGradient(
                                colors: [Color(red: 0.86, green: 1, blue: 0.45), ArcadePalette.lime, Color(red: 0.52, green: 0.84, blue: 0.22)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            .frame(width: buttonSize, height: buttonSize)
                            .overlay(Circle().stroke(.white.opacity(0.3), lineWidth: 1))
                            .shadow(color: ArcadePalette.lime.opacity(0.25), radius: 25, y: 10)
                            .scaleEffect(pulse ? 0.97 : 1)
                        VStack(spacing: 4) {
                            Image(systemName: "hand.tap.fill")
                                .font(.system(size: 25, weight: .black))
                            Text("TAP")
                                .font(.system(size: 20, weight: .black, design: .rounded))
                                .tracking(1.4)
                        }
                        .foregroundStyle(ArcadePalette.ink)
                        .scaleEffect(pulse ? 0.98 : 1)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 238)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(phase == .idle ? "Start Tap Frenzy" : "Tap to score")
                .accessibilityHint("10-second round. Tap as quickly as you can.")

                Text(phase == .idle ? "First tap starts the round" : "Quick taps build your multiplier")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(ArcadePalette.muted)
            }

            HStack(spacing: 8) {
                Image(systemName: "trophy.fill")
                    .foregroundStyle(ArcadePalette.lime)
                Text("BEST")
                    .foregroundStyle(ArcadePalette.muted)
                Spacer()
                Text("\(highScore)")
                    .font(.system(size: 16, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
            }
            .font(.system(size: 10, weight: .heavy, design: .rounded))
            .tracking(0.8)
            .padding(.horizontal, 4)
        }
    }

    private var scoreCard: some View {
        ArcadePanel {
            VStack(alignment: .leading, spacing: 4) {
                Text("SCORE")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .tracking(1.3)
                    .foregroundStyle(ArcadePalette.muted)
                Text("\(score)")
                    .font(.system(size: 43, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var timeCard: some View {
        ArcadePanel {
            VStack(alignment: .leading, spacing: 4) {
                Text("TIME")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .tracking(1.3)
                    .foregroundStyle(ArcadePalette.muted)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(max(0, Int(ceil(timeRemaining))))")
                        .font(.system(size: 43, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(timeRemaining <= 3 ? ArcadePalette.coral : ArcadePalette.lime)
                    Text("SEC")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(ArcadePalette.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var resultContent: some View {
        VStack(spacing: 18) {
            VStack(spacing: 10) {
                Image(systemName: setPersonalBest ? "trophy.fill" : "flag.checkered")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(ArcadePalette.lime)
                    .frame(width: 72, height: 72)
                    .background(ArcadePalette.lime.opacity(0.12), in: Circle())
                Text(setPersonalBest ? "New best!" : "Time's up")
                    .font(.system(size: 29, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
            .padding(.top, 12)

            HStack(spacing: 12) {
                resultTile(label: "SCORE", value: "\(score)", tint: ArcadePalette.lime)
                resultTile(label: "BEST", value: "\(highScore)", tint: ArcadePalette.cyan)
            }

            ArcadeActionButton(title: "Play Again", symbol: "arrow.clockwise", tint: ArcadePalette.lime) {
                resetRound()
            }
            ArcadeActionButton(title: "Home", symbol: "house.fill", tint: ArcadePalette.lime, prominent: false) {
                dismiss()
            }
        }
        .padding(.top, 20)
    }

    private func resultTile(label: String, value: String, tint: Color) -> some View {
        VStack(spacing: 7) {
            Text(label)
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .tracking(0.9)
                .foregroundStyle(ArcadePalette.muted)
            Text(value)
                .font(.system(size: 27, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 19)
        .background(ArcadePalette.panel, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
    }

    private func handleTap() {
        let now = Date()
        if phase == .idle {
            roundDeadline = now.addingTimeInterval(10)
            phase = .playing
        }

        guard phase == .playing, let deadline = roundDeadline, now < deadline else {
            if phase == .playing { finishRound() }
            return
        }

        if let previous = lastTapAt, now.timeIntervalSince(previous) <= 0.3 {
            multiplier = min(multiplier + 1, 3)
        } else {
            multiplier = 1
        }
        lastTapAt = now
        score += multiplier
        tapsThisRound += 1
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.1)) {
            pulse.toggle()
        }
    }

    private func updateTimer(_ now: Date) {
        guard phase == .playing, let deadline = roundDeadline else { return }
        let remaining = deadline.timeIntervalSince(now)
        timeRemaining = max(0, remaining)
        if remaining <= 0 { finishRound() }
    }

    private func finishRound() {
        guard phase == .playing else { return }
        timeRemaining = 0
        phase = .over
        setPersonalBest = score > highScore
        highScore = max(highScore, score)
        totalGamesPlayed += 1
    }

    private func resetRound() {
        lastTapAt = nil
        multiplier = 1
        tapsThisRound = 0
        score = 0
        timeRemaining = 10
        roundDeadline = nil
        phase = .idle
        setPersonalBest = false
    }
}
