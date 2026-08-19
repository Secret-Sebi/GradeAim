import SwiftUI

struct SubjectRow: View {
    let subject: Subject
    let average: Double?
    var showTarget: Bool = false
    var target: Double?

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(subject.color)
                .frame(width: 12, height: 12)

            VStack(alignment: .leading, spacing: 2) {
                Text(subject.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.primaryText)
                if showTarget, let target {
                    Text("Ziel: \(GradeCalculator.formatAverage(target)) Pkt.")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }

            Spacer()

            if let avg = average {
                Text("\(GradeCalculator.formatAverage(avg)) Pkt.")
                    .font(.title3.bold())
                    .foregroundStyle(AppTheme.pointColor(for: avg))
            } else {
                Text("–")
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .padding(.vertical, 4)
    }
}

struct PointBadge: View {
    let points: Int

    var body: some View {
        Text(GradeCalculator.formatPoints(points))
            .font(.headline.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(AppTheme.pointColor(for: Double(points)))
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    init(points: Int) { self.points = points }
    init(grade: Double) { self.points = Int(grade.rounded()) }
}
