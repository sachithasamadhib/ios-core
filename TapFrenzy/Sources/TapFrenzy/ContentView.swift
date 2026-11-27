import SwiftUI

struct ContentView: View {
    @AppStorage("highScore") private var tapFrenzyBest = 0
    @AppStorage("lightItUpHighScore") private var lightItUpBest = 0
    @AppStorage("totalGamesPlayed") private var totalGamesPlayed = 0

    var body: some View {
        NavigationStack {
            ZStack {
                ArcadeBackdrop()

                ScrollView {
                    VStack(alignment: .leading, spacing: 19) {
                        header

                        VStack(alignment: .leading, spacing: 11) {
                            NavigationLink {
                                TapFrenzyView()
                            } label: {
                                GameModeCard(
                                    title: "Tap Frenzy",
                                    subtitle: "Tap fast.",
                                    best: tapFrenzyBest,
                                    accent: ArcadePalette.lime,
                                    style: .tap
                                )
                            }
                            .buttonStyle(ArcadePressStyle())

                            NavigationLink {
                                LightItUpView()
                            } label: {
                                GameModeCard(
                                    title: "Light It Up",
                                    subtitle: "Hit the lit tile.",
                                    best: lightItUpBest,
                                    accent: ArcadePalette.cyan,
                                    style: .lights
                                )
                            }
                            .buttonStyle(ArcadePressStyle())
                        }

                        HStack(spacing: 12) {
                            StatTile(label: "TAP BEST", value: "\(tapFrenzyBest)", tint: ArcadePalette.lime)
                            StatTile(label: "LIGHT BEST", value: "\(lightItUpBest)", tint: ArcadePalette.cyan)
                            StatTile(label: "GAMES", value: "\(totalGamesPlayed)", tint: ArcadePalette.violet)
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 22)
                    .padding(.bottom, 30)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(ArcadePalette.lime)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(ArcadePalette.lime)
                        .frame(width: 42, height: 42)
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 21, weight: .black))
                        .foregroundStyle(ArcadePalette.ink)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("NIGHT SHIFT")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .tracking(2.1)
                        .foregroundStyle(.white)
                    Text("ARCADE")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .tracking(2.7)
                        .foregroundStyle(ArcadePalette.lime)
                }

                Spacer()
            }

            Text("Choose a game.")
                .font(.system(size: 31, weight: .heavy, design: .rounded))
                .tracking(-1.1)
                .foregroundStyle(.white)
        }
    }
}

private struct GameModeCard: View {
    enum Artwork: Equatable {
        case tap
        case lights
    }

    let title: String
    let subtitle: String
    let best: Int
    let accent: Color
    let style: Artwork

    var body: some View {
        HStack(spacing: 13) {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 23, weight: .heavy, design: .rounded))
                        .tracking(-0.5)
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(ArcadePalette.muted)
                }

                HStack(spacing: 6) {
                    Text("BEST")
                        .font(.system(size: 9, weight: .heavy, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(ArcadePalette.muted)
                    Text("\(best)")
                        .font(.system(size: 13, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(accent)
                    Spacer()
                    Text("PLAY")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(.white)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(accent)
                }
            }

            Spacer(minLength: 0)
            artwork
                .frame(width: 94, height: 112)
                .accessibilityHidden(true)
        }
        .padding(17)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(ArcadePalette.panel)
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(accent.opacity(0.25), lineWidth: 1)
                }
        }
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2)
                .fill(accent)
                .frame(width: 3, height: 42)
                .padding(.leading, 0)
        }
        .shadow(color: accent.opacity(0.08), radius: 20, y: 10)
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens \(title)")
    }

    @ViewBuilder
    private var artwork: some View {
        switch style {
        case .tap:
            ZStack {
                Circle()
                    .fill(accent.opacity(0.08))
                    .frame(width: 86, height: 86)
                Circle()
                    .stroke(accent.opacity(0.24), lineWidth: 1)
                    .frame(width: 72, height: 72)
                Circle()
                    .fill(LinearGradient(colors: [accent, Color(red: 0.48, green: 0.93, blue: 0.30)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 55, height: 55)
                    .shadow(color: accent.opacity(0.28), radius: 14)
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(ArcadePalette.ink)
                Image(systemName: "plus")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(accent)
                    .offset(x: 35, y: -35)
                Image(systemName: "plus")
                    .font(.system(size: 7, weight: .black))
                    .foregroundStyle(accent.opacity(0.65))
                    .offset(x: -36, y: 30)
            }
        case .lights:
            VStack(spacing: 6) {
                ForEach(0..<3) { row in
                    HStack(spacing: 6) {
                        ForEach(0..<3) { column in
                            let isLit = row == 1 && column == 2
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(isLit ? accent : ArcadePalette.ink)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .stroke(accent.opacity(isLit ? 0.9 : 0.25), lineWidth: 1)
                                }
                                .overlay {
                                    if isLit {
                                        Image(systemName: "sparkle")
                                            .font(.system(size: 13, weight: .black))
                                            .foregroundStyle(ArcadePalette.ink)
                                    }
                                }
                                .shadow(color: isLit ? accent.opacity(0.45) : .clear, radius: 9)
                                .frame(width: 25, height: 25)
                        }
                    }
                }
            }
        }
    }
}

private struct StatTile: View {
    let label: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(label)
                .font(.system(size: 8, weight: .heavy, design: .rounded))
                .tracking(0.6)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .foregroundStyle(ArcadePalette.muted)
            Text(value)
                .font(.system(size: 20, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 13)
        .background(ArcadePalette.panel.opacity(0.85), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .stroke(.white.opacity(0.06), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

struct ArcadePressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
    }
}
