import SwiftUI
import AppKit

/// Native window vibrancy (the translucent, blurred popover material) behind the panel.
struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .popover
    var blending: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blending
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material
        view.blendingMode = blending
    }
}

/// A macOS 14-compatible liquid-glass layer. Native vibrancy supplies the blur while
/// these slow, translucent highlights create moving refraction in the panel.
struct LiquidGlassOverlay: View {
    @State private var phase = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.16))
                    .frame(width: proxy.size.width * 0.72)
                    .blur(radius: 24)
                    .offset(x: phase ? proxy.size.width * 0.38 : -proxy.size.width * 0.35,
                            y: phase ? -proxy.size.height * 0.35 : proxy.size.height * 0.38)
                Circle()
                    .fill(Theme.accent.opacity(0.10))
                    .frame(width: proxy.size.width * 0.58)
                    .blur(radius: 30)
                    .offset(x: phase ? -proxy.size.width * 0.40 : proxy.size.width * 0.32,
                            y: phase ? proxy.size.height * 0.35 : -proxy.size.height * 0.32)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .allowsHitTesting(false)
        .blendMode(.plusLighter)
        .opacity(0.72)
        .onAppear {
            withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) {
                phase = true
            }
        }
    }
}
