import SwiftUI

extension View {
    @ViewBuilder
    func studioGlass(radius: CGFloat, interactive: Bool = false) -> some View {
        modifier(StudioGlass(radius: radius, interactive: interactive))
    }
}

private struct StudioGlass: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var opaque
    let radius: CGFloat
    let interactive: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        if opaque {
            content
                .background(Color(white: 0.14), in: shape)
                .overlay { shape.strokeBorder(.white.opacity(0.28)).allowsHitTesting(false) }
        } else if #available(iOS 26.0, *) {
            content.glassEffect(.regular.interactive(interactive), in: shape)
        } else {
            content
                .background(.thinMaterial, in: shape)
                .overlay {
                    shape.strokeBorder(.linearGradient(colors: [.white.opacity(0.3), .white.opacity(0.08)],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing))
                        .allowsHitTesting(false)
                }
        }
    }
}

struct EmptyPrint: View {
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let sun = CGRect(x: w * 0.62, y: h * 0.15, width: h * 0.24, height: h * 0.24)
            context.fill(Path(ellipseIn: sun), with: .linearGradient(
                Gradient(colors: [Color(white: 0.9), Color(white: 0.35)]),
                startPoint: CGPoint(x: sun.midX, y: sun.minY), endPoint: CGPoint(x: sun.midX, y: sun.maxY)))
            for layer in 0..<3 {
                let level = h * (0.49 + CGFloat(layer) * 0.16)
                let offset = CGFloat(layer) * 2.2
                var ridge = Path()
                for i in 0...80 {
                    let t = CGFloat(i) / 80
                    let wave = sin(t * 5 + offset) * 0.10 + sin(t * 11 + offset) * 0.035
                    let point = CGPoint(x: t * w, y: level + h * wave)
                    if i == 0 { ridge.move(to: point) } else { ridge.addLine(to: point) }
                }
                var fill = ridge
                fill.addLine(to: CGPoint(x: w, y: h))
                fill.addLine(to: CGPoint(x: 0, y: h))
                fill.closeSubpath()
                let tone = 0.30 - Double(layer) * 0.065
                context.fill(fill, with: .linearGradient(Gradient(colors: [Color(white: tone), .black]),
                                                         startPoint: CGPoint(x: 0, y: level),
                                                         endPoint: CGPoint(x: w * 0.15, y: h)))
                context.stroke(ridge, with: .color(.white.opacity(0.24)), lineWidth: 0.65)
            }
        }
        .background(LinearGradient(colors: [Color(white: 0.05), Color(white: 0.15)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .accessibilityHidden(true)
    }
}
