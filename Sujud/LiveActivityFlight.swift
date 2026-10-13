//
//  LiveActivityFlight.swift
//  Sujud
//
//  Shows where a Live Activity went: the tapped prayer lights up, turns
//  into a pill like the Dynamic Island's with the prayer and its countdown,
//  and flies up into the island, or off the top on iPhones without one.
//

#if os(iOS)
import SwiftUI
import UIKit

struct LiveActivityFlight: Identifiable {
    let id = UUID()
    /// The tapped row, in global coordinates.
    let source: CGRect
    let name: String
    let countdown: String
}

struct LiveActivityFlightView: View {
    let flight: LiveActivityFlight
    let onFinish: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = Phase.lifted

    private enum Phase {
        /// A highlight over the tapped row.
        case lifted
        /// A pill over the Dynamic Island, showing the countdown.
        case docked
        /// Faded out: into the island, or where it started with Reduce Motion on.
        case gone
    }

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            let rect = frame(for: phase)
            let shape = RoundedRectangle(cornerRadius: phase == .lifted ? 16 : rect.height / 2, style: .continuous)
            ZStack {
                shape.fill(Color(.tertiarySystemFill))
                    .opacity(phase == .lifted ? 1 : 0)
                shape.fill(.black)
                    .opacity(phase == .lifted ? 0 : 1)
                HStack {
                    Text(flight.name)
                    Spacer(minLength: 8)
                    Text(flight.countdown)
                        .monospacedDigit()
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .padding(.horizontal, 16)
                .opacity(phase == .docked ? 1 : 0)
            }
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX - origin.x, y: rect.midY - origin.y)
            .opacity(phase == .gone ? 0 : 1)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            if reduceMotion {
                try? await Task.sleep(for: .milliseconds(400))
                withAnimation(.easeOut(duration: 0.3)) { phase = .gone }
            } else {
                try? await Task.sleep(for: .milliseconds(150))
                withAnimation(.spring(duration: 0.5, bounce: 0.2)) { phase = .docked }
                try? await Task.sleep(for: .milliseconds(1100))
                withAnimation(.easeIn(duration: 0.3)) { phase = .gone }
            }
            try? await Task.sleep(for: .milliseconds(300))
            onFinish()
        }
    }

    private func frame(for phase: Phase) -> CGRect {
        let row = flight.source.insetBy(dx: -12, dy: 0)
        switch phase {
        case .lifted:
            return row
        case .docked:
            return island
        case .gone:
            if reduceMotion { return row }
            // Shrinks back to the bare island, as if it had taken the countdown in.
            return CGRect(x: island.midX - 63, y: island.minY, width: 126, height: island.height)
        }
    }

    /// The Dynamic Island, widened as it is around a compact Live Activity.
    /// Without one, just above the top of the screen.
    private var island: CGRect {
        let window = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first
        let screenWidth = window?.bounds.width ?? 390
        let safeTop = window?.safeAreaInsets.top ?? 0
        let width = min(screenWidth - 200, 250)
        let height: CGFloat = 37
        // iPhones with a Dynamic Island have a taller status bar than those
        // with a notch, and the island sits in the middle of it.
        let hasIsland = safeTop > 51
        let y = hasIsland ? safeTop / 2 - height / 2 : -height - 8
        return CGRect(x: (screenWidth - width) / 2, y: y, width: width, height: height)
    }
}
#endif
