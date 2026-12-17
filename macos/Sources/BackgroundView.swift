import AppKit
import SwiftUI

struct PeacefulBackgroundView: View {
    let theme: BackgroundTheme
    let customImagePath: String?
    let dimOpacity: Double

    var body: some View {
        ZStack {
            if theme == .customImage, let path = customImagePath, let nsImage = NSImage(contentsOfFile: path) {
                Image(nsImage: nsImage)
                    .resizable()
                    .scaledToFill()
            } else {
                scenicCanvas
            }

            Color.black.opacity(dimOpacity)
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var scenicCanvas: some View {
        switch theme {
        case .mistyForest:
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.09, green: 0.16, blue: 0.18),
                        Color(red: 0.14, green: 0.25, blue: 0.24),
                        Color(red: 0.07, green: 0.12, blue: 0.13)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Canvas { ctx, size in
                    // Soft morning mist glow
                    let mistRect = CGRect(x: size.width * 0.1, y: size.height * 0.15, width: size.width * 0.8, height: size.height * 0.45)
                    ctx.fill(Path(ellipseIn: mistRect), with: .radialGradient(
                        Gradient(colors: [Color.white.opacity(0.14), .clear]),
                        center: CGPoint(x: size.width * 0.5, y: size.height * 0.35),
                        startRadius: 10,
                        endRadius: size.width * 0.45
                    ))

                    // Layered pine hills
                    drawMountainLayer(ctx: &ctx, size: size, baseY: 0.58, amp: 0.08, seed: 1, color: Color(red: 0.08, green: 0.18, blue: 0.17).opacity(0.7))
                    drawMountainLayer(ctx: &ctx, size: size, baseY: 0.70, amp: 0.06, seed: 3, color: Color(red: 0.05, green: 0.13, blue: 0.12).opacity(0.85))
                    drawMountainLayer(ctx: &ctx, size: size, baseY: 0.82, amp: 0.05, seed: 7, color: Color(red: 0.03, green: 0.08, blue: 0.08))
                }
            }

        case .cozySunset:
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.16, green: 0.12, blue: 0.28),
                        Color(red: 0.55, green: 0.26, blue: 0.35),
                        Color(red: 0.88, green: 0.49, blue: 0.31)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Canvas { ctx, size in
                    let sunCenter = CGPoint(x: size.width * 0.65, y: size.height * 0.42)
                    let sunRadius = min(size.width, size.height) * 0.14
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: sunCenter.x - sunRadius, y: sunCenter.y - sunRadius, width: sunRadius * 2, height: sunRadius * 2)),
                        with: .color(Color(red: 1.0, green: 0.82, blue: 0.55).opacity(0.75))
                    )
                    drawMountainLayer(ctx: &ctx, size: size, baseY: 0.65, amp: 0.07, seed: 2, color: Color(red: 0.22, green: 0.12, blue: 0.23).opacity(0.8))
                    drawMountainLayer(ctx: &ctx, size: size, baseY: 0.78, amp: 0.05, seed: 5, color: Color(red: 0.12, green: 0.07, blue: 0.15))
                }
            }

        case .starryNight:
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.03, green: 0.05, blue: 0.13),
                        Color(red: 0.07, green: 0.11, blue: 0.24),
                        Color(red: 0.04, green: 0.06, blue: 0.14)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Canvas { ctx, size in
                    for i in 0..<85 {
                        let fx = CGFloat((i * 73 + 19) % 997) / 997.0
                        let fy = CGFloat((i * 137 + 41) % 701) / 900.0
                        let r = CGFloat((i % 3) + 1) * 0.9
                        let alpha = 0.25 + Double(i % 5) * 0.14
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: fx * size.width, y: fy * size.height, width: r, height: r)),
                            with: .color(.white.opacity(alpha))
                        )
                    }
                    drawMountainLayer(ctx: &ctx, size: size, baseY: 0.78, amp: 0.06, seed: 4, color: Color(red: 0.02, green: 0.03, blue: 0.09))
                }
            }

        case .rainyWindow:
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.07, green: 0.10, blue: 0.16),
                        Color(red: 0.12, green: 0.17, blue: 0.24),
                        Color(red: 0.06, green: 0.08, blue: 0.13)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Canvas { ctx, size in
                    // Warm city bokeh orbs
                    let bokehColors: [Color] = [.orange.opacity(0.18), .yellow.opacity(0.14), .cyan.opacity(0.14), .pink.opacity(0.12)]
                    for i in 0..<18 {
                        let x = CGFloat((i * 193 + 50) % 900) / 900.0 * size.width
                        let y = CGFloat((i * 271 + 90) % 700) / 700.0 * size.height
                        let d = CGFloat(30 + (i % 5) * 18)
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                            with: .color(bokehColors[i % bokehColors.count])
                        )
                    }
                    // Subtle rain streaks
                    for i in 0..<45 {
                        let x = CGFloat((i * 89 + 13) % 991) / 991.0 * size.width
                        let y = CGFloat((i * 157 + 29) % 887) / 887.0 * size.height
                        var p = Path()
                        p.move(to: CGPoint(x: x, y: y))
                        p.addLine(to: CGPoint(x: x - 4, y: y + 26))
                        ctx.stroke(p, with: .color(.white.opacity(0.12)), lineWidth: 1)
                    }
                }
            }

        case .zenMinimal, .customImage:
            LinearGradient(
                colors: [
                    Color(red: 0.10, green: 0.11, blue: 0.14),
                    Color(red: 0.15, green: 0.17, blue: 0.21)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private func drawMountainLayer(ctx: inout GraphicsContext, size: CGSize, baseY: CGFloat, amp: CGFloat, seed: Int, color: Color) {
        var path = Path()
        let steps = 16
        path.move(to: CGPoint(x: 0, y: size.height))
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let wave = sin(t * .pi * 3.0 + CGFloat(seed)) * 0.5 + cos(t * .pi * 5.0 + CGFloat(seed * 2)) * 0.5
            let y = size.height * (baseY + wave * amp)
            path.addLine(to: CGPoint(x: t * size.width, y: y))
        }
        path.addLine(to: CGPoint(x: size.width, y: size.height))
        path.closeSubpath()
        ctx.fill(path, with: .color(color))
    }
}
