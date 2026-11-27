import SwiftUI

enum ArcadePalette {
    static let ink = Color(red: 0.035, green: 0.055, blue: 0.105)
    static let background = Color(red: 0.045, green: 0.065, blue: 0.125)
    static let panel = Color(red: 0.085, green: 0.115, blue: 0.195)
    static let muted = Color(red: 0.58, green: 0.64, blue: 0.75)
    static let lime = Color(red: 0.76, green: 0.98, blue: 0.30)
    static let cyan = Color(red: 0.30, green: 0.86, blue: 0.98)
    static let violet = Color(red: 0.68, green: 0.52, blue: 0.98)
    static let coral = Color(red: 1.0, green: 0.39, blue: 0.45)
}

struct ArcadeBackdrop: View {
    var body: some View {
        ZStack {
            ArcadePalette.background
            Circle()
                .fill(ArcadePalette.violet.opacity(0.12))
                .frame(width: 260, height: 260)
                .blur(radius: 90)
                .offset(x: 160, y: -330)
            Circle()
                .fill(ArcadePalette.cyan.opacity(0.07))
                .frame(width: 220, height: 220)
                .blur(radius: 80)
                .offset(x: -170, y: 350)
        }
        .ignoresSafeArea()
    }
}

struct ArcadePanel<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(18)
            .background(ArcadePalette.panel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(.white.opacity(0.07), lineWidth: 1)
            }
    }
}

struct ArcadeHeader: View {
    let title: String
    let tint: Color
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: dismiss) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(ArcadePalette.panel, in: Circle())
                    .overlay(Circle().stroke(.white.opacity(0.08), lineWidth: 1))
            }
            .buttonStyle(ArcadePressStyle())
            .accessibilityLabel("Back to arcade home")

            VStack(alignment: .leading, spacing: 2) {
                Text("NIGHT SHIFT ARCADE")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(size: 21, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }

            Spacer()

            Image(systemName: "bolt.fill")
                .font(.system(size: 16, weight: .black))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.1), in: Circle())
        }
    }
}

struct ArcadeActionButton: View {
    let title: String
    let symbol: String
    let tint: Color
    var prominent = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .heavy))
                Text(title)
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
            }
            .foregroundStyle(prominent ? ArcadePalette.ink : .white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
            .background {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(prominent ? tint : ArcadePalette.panel)
                    .overlay {
                        if !prominent {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(.white.opacity(0.1), lineWidth: 1)
                        }
                    }
            }
        }
        .buttonStyle(ArcadePressStyle())
    }
}
