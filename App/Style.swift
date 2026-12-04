import SwiftUI
import UIKit

enum AppStyle {
    static let accent = Color(red: 0.16, green: 0.47, blue: 0.98)
    static let green = Color(red: 0.20, green: 0.72, blue: 0.44)
    static let orange = Color(red: 0.95, green: 0.60, blue: 0.15)
    static let card = Color(UIColor.secondarySystemGroupedBackground)
}

struct Card<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppStyle.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct StatusDot: View {
    let done: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(done ? AppStyle.green.opacity(0.16) : AppStyle.orange.opacity(0.16))
                .frame(width: 26, height: 26)
            Image(systemName: done ? "checkmark" : "exclamationmark")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(done ? AppStyle.green : AppStyle.orange)
        }
    }
}

struct StepRow: View {
    let index: Int
    let title: String
    let detail: String
    let done: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(done ? AppStyle.green.opacity(0.16) : AppStyle.accent.opacity(0.12))
                    .frame(width: 26, height: 26)
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppStyle.green)
                } else {
                    Text("\(index)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(AppStyle.accent)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
