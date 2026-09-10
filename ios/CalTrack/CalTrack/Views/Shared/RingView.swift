import SwiftUI

/// A circular progress ring. Beyond 100% it turns amber and draws a second,
/// darker arc for the overshoot.
struct RingView: View {
    let progress: Double
    var lineWidth: CGFloat = 14
    var tint: Color?

    private var clamped: Double { min(max(progress, 0), 1) }
    private var overshoot: Double { min(max(progress - 1, 0), 1) }
    private var color: Color { tint ?? (progress > 1 ? .orange : .green) }

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.18), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: clamped)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))

            if overshoot > 0 {
                Circle()
                    .trim(from: 0, to: overshoot)
                    .stroke(Color.red.opacity(0.8), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
        .animation(.snappy, value: progress)
        .accessibilityHidden(true)
    }
}

/// A labelled horizontal progress bar, used for the macro breakdown.
struct MacroBar: View {
    let title: String
    let value: Double
    let goal: Double
    let color: Color

    private var progress: Double { goal > 0 ? min(value / goal, 1) : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.caption.weight(.medium))
                Spacer()
                Text("\(value.gramText) / \(goal.gramText) g")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(color.opacity(0.18))
                    Capsule().fill(color).frame(width: proxy.size.width * progress)
                }
            }
            .frame(height: 6)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value.gramText) of \(goal.gramText) grams")
    }
}
