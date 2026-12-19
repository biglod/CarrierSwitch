import SwiftUI
import UIKit

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 8) & 0xff) / 255,
            blue: Double(hex & 0xff) / 255,
            opacity: alpha
        )
    }

    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }

    static let csBackground = dynamic(light: UIColor(red: 0.953, green: 0.965, blue: 0.988, alpha: 1),
                                      dark: UIColor(red: 0.041, green: 0.052, blue: 0.071, alpha: 1))
    static let csCard = dynamic(light: UIColor.white,
                                dark: UIColor(red: 0.087, green: 0.104, blue: 0.132, alpha: 1))
    static let csCardStroke = dynamic(light: UIColor.black.withAlphaComponent(0.055),
                                      dark: UIColor.white.withAlphaComponent(0.07))
    static let csMuted = dynamic(light: UIColor(red: 0.38, green: 0.41, blue: 0.48, alpha: 1),
                                 dark: UIColor(red: 0.61, green: 0.65, blue: 0.73, alpha: 1))
    static let csAccent = Color(red: 0.13, green: 0.42, blue: 0.96)
    static let csTeal = Color(red: 0.04, green: 0.65, blue: 0.64)
    static let csOrange = Color(red: 0.92, green: 0.52, blue: 0.13)
    static let csGreen = Color(red: 0.10, green: 0.69, blue: 0.42)
    static let csPurple = Color(red: 0.43, green: 0.31, blue: 0.90)
}

struct AppBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack(alignment: .top) {
            Color.csBackground.ignoresSafeArea()
            Circle()
                .fill(Color.csAccent.opacity(colorScheme == .dark ? 0.16 : 0.11))
                .frame(width: 390, height: 390)
                .blur(radius: 72)
                .offset(x: 155, y: -210)
            Circle()
                .fill(Color.csTeal.opacity(colorScheme == .dark ? 0.10 : 0.08))
                .frame(width: 300, height: 300)
                .blur(radius: 68)
                .offset(x: -190, y: 40)
        }
        .ignoresSafeArea()
    }
}

struct Card<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let padding: CGFloat
    let content: Content

    init(padding: CGFloat = 18, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.csCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.csCardStroke, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0 : 0.045),
                    radius: 18, x: 0, y: 8)
    }
}

struct SectionHeading: View {
    let title: String
    let subtitle: String?

    init(_ title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
            if let subtitle {
                Text(subtitle)
                    .font(.footnote)
                    .foregroundColor(Color.csMuted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StatusDot: View {
    let color: Color
    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 7, height: 7)
            .overlay(Circle().stroke(color.opacity(0.25), lineWidth: 4).padding(-3))
    }
}

extension View {
    func csPressable() -> some View {
        buttonStyle(CSPlainButtonStyle())
    }
}

struct CSPlainButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
