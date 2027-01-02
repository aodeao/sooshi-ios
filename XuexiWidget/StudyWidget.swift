import SwiftUI
import WidgetKit
import ActivityKit

/* 灵动岛 / 锁屏实时活动：上面写正在做什么、做的是哪一套，中间进度条，
   点它回到 App。logo 用代码画的同一套几何（不依赖图片资源，避免缺图出灰块）。 */

struct StudyLiveWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyActivityAttributes.self) { context in
            /* 锁屏 / 通知中心：跟灵动岛同一套排布，只是横着放 */
            HStack(spacing: 12) {
                KindBadge(kind: context.attributes.kind, size: 40)
                VStack(alignment: .leading, spacing: 5) {
                    Text(headline(context))
                        .font(.system(size: 16, weight: .bold))
                        .lineLimit(1)
                    Text(kindText(context.attributes.kind))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    ProgressView(value: ratio(context))
                        .tint(.indigo)
                    Text(progressText(context))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 6)
                LogoBadge(size: 30)
            }
            .padding(14)
            .activityBackgroundTint(Color(white: 0.06))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                /* 左边：正在做的是什么（练习 / 背题 / 口语），用对应的标志 */
                DynamicIslandExpandedRegion(.leading) {
                    KindBadge(kind: context.attributes.kind, size: 54)
                        .padding(.leading, 6)
                        .padding(.top, 4)
                }
                /* 右边：学习比较通自己的 logo */
                DynamicIslandExpandedRegion(.trailing) {
                    LogoBadge(size: 40)
                        .padding(.trailing, 6)
                        .padding(.top, 4)
                }
                /* 中间两行：上面是正在做的这套试卷名，下面是做题/背题复习/口语练习 */
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(headline(context))
                            .font(.system(size: 19, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                        Text(kindText(context.attributes.kind))
                            .font(.system(size: 14))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                /* 下面：进度条 */
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 7) {
                        ProgressView(value: ratio(context))
                            .tint(.indigo)
                            .scaleEffect(x: 1, y: 1.9, anchor: .center)
                        HStack(spacing: 6) {
                            Text(context.state.title)
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(progressText(context))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.top, 1)
                    .padding(.bottom, 2)
                }
            } compactLeading: {
                KindBadge(kind: context.attributes.kind, size: 17)
            } compactTrailing: {
                Text("\(context.state.done)/\(context.state.total)")
                    .font(.system(size: 12, weight: .semibold))
            } minimal: {
                LogoBadge(size: 16)
            }
            .keylineTint(.indigo)
        }
    }

    private func headline(_ context: ActivityViewContext<StudyActivityAttributes>) -> String {
        let deck = context.state.deck.trimmingCharacters(in: .whitespacesAndNewlines)
        return deck.isEmpty ? "自由练习" : deck
    }

    private func kindText(_ kind: String) -> String {
        if kind == "review" { return "背题复习" }
        if kind == "oral" { return "口语练习" }
        return "做题中"
    }

    private func ratio(_ context: ActivityViewContext<StudyActivityAttributes>) -> Double {
        let total = max(context.state.total, 1)
        return min(1, max(0, Double(context.state.done) / Double(total)))
    }

    private func progressText(_ context: ActivityViewContext<StudyActivityAttributes>) -> String {
        let unit = context.attributes.kind == "oral" ? "句" : "题"
        return "\(context.state.done) / \(max(context.state.total, 1)) \(unit)"
    }
}

/* 正在做什么：练习=折角试卷、背题=叠卡片带勾、口语=话筒。自己画的线性图标，不用 emoji。 */
struct KindBadge: View {
    var kind: String
    var size: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
            .fill(bg)
            .frame(width: size, height: size)
            .overlay(
                KindGlyph(kind: kind)
                    .stroke(tint, style: StrokeStyle(lineWidth: max(1.3, size * 0.055),
                                                     lineCap: .round, lineJoin: .round))
                    .frame(width: size * 0.62, height: size * 0.62)
            )
    }

    private var bg: Color {
        if kind == "review" { return Color(red: 0.99, green: 0.90, blue: 0.95) }
        if kind == "oral" { return Color(red: 1.0, green: 0.89, blue: 0.90) }
        return Color(red: 0.88, green: 0.91, blue: 1.0)
    }

    private var tint: Color {
        if kind == "review" { return Color(red: 0.74, green: 0.09, blue: 0.36) }
        if kind == "oral" { return Color(red: 0.75, green: 0.07, blue: 0.24) }
        return Color(red: 0.26, green: 0.22, blue: 0.79)
    }
}

struct KindGlyph: Shape {
    var kind: String

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let s = min(rect.width, rect.height) / 24
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * s, y: rect.minY + y * s)
        }
        if kind == "review" {
            /* 两张卡片叠着，靠前的打勾 */
            p.move(to: pt(8.6, 4.6))
            p.addLine(to: pt(19.4, 4.6))
            p.addLine(to: pt(19.4, 15.4))
            p.move(to: pt(5.4, 7.8))
            p.addLine(to: pt(5.4, 19.2))
            p.addLine(to: pt(16.2, 19.2))
            p.move(to: pt(8.4, 13.4))
            p.addLine(to: pt(10.6, 15.6))
            p.addLine(to: pt(14.4, 11.2))
        } else if kind == "oral" {
            /* 话筒：胶囊 + 弧 + 立杆 */
            p.addRoundedRect(in: CGRect(x: rect.minX + 9.1 * s, y: rect.minY + 3.2 * s,
                                        width: 5.8 * s, height: 10.4 * s),
                             cornerSize: CGSize(width: 2.9 * s, height: 2.9 * s))
            p.move(to: pt(5.8, 11.2))
            p.addCurve(to: pt(18.2, 11.2), control1: pt(6.4, 19.4), control2: pt(17.6, 19.4))
            p.move(to: pt(12, 19.0))
            p.addLine(to: pt(12, 21.4))
        } else {
            /* 折角试卷 + 两行字 */
            p.move(to: pt(6.2, 3.8))
            p.addLine(to: pt(14.6, 3.8))
            p.addLine(to: pt(18.2, 7.4))
            p.addLine(to: pt(18.2, 20.2))
            p.addLine(to: pt(6.2, 20.2))
            p.closeSubpath()
            p.move(to: pt(14.6, 3.8))
            p.addLine(to: pt(14.6, 7.4))
            p.addLine(to: pt(18.2, 7.4))
            p.move(to: pt(9.0, 12.2))
            p.addLine(to: pt(15.4, 12.2))
            p.move(to: pt(9.0, 15.6))
            p.addLine(to: pt(13.2, 15.6))
        }
        return p
    }
}

/* App 图标：优先用打包进来的官方 logo 图（比较通那张紫底白书 + 绿勾），
   万一取不到再退回代码画的同款几何，绝不会出现灰块。 */
struct LogoBadge: View {
    var size: CGFloat

    var body: some View {
        if let ui = UIImage(named: "AppLogo") {
            Image(uiImage: ui)
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.357, green: 0.357, blue: 0.839),
                                              Color(red: 0.486, green: 0.486, blue: 0.910)],
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
                .frame(width: size, height: size)
                .overlay(
                    LogoGlyph()
                        .stroke(Color.white,
                                style: StrokeStyle(lineWidth: max(1.0, size * 0.062),
                                                   lineCap: .round, lineJoin: .round))
                        .frame(width: size * 0.62, height: size * 0.62)
                )
        }
    }
}

struct LogoGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let s = min(rect.width, rect.height) / 24
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * s, y: rect.minY + y * s)
        }
        /* 左侧书页 */
        p.move(to: pt(12, 6.4))
        p.addLine(to: pt(5.2, 4.6))
        p.addLine(to: pt(5.2, 17.4))
        p.addLine(to: pt(12, 19.2))
        p.closeSubpath()
        /* 右侧书页 */
        p.move(to: pt(12, 6.4))
        p.addLine(to: pt(18.8, 4.6))
        p.addLine(to: pt(18.8, 17.4))
        p.addLine(to: pt(12, 19.2))
        p.closeSubpath()
        /* 书脊 */
        p.move(to: pt(12, 6.4))
        p.addLine(to: pt(12, 19.2))
        /* 右页两行字 */
        p.move(to: pt(14.2, 9.6))
        p.addLine(to: pt(16.8, 9.6))
        p.move(to: pt(14.2, 12.6))
        p.addLine(to: pt(16.8, 12.6))
        return p
    }
}

@main
struct XuexiWidgets: WidgetBundle {
    var body: some Widget {
        StudyLiveWidget()
    }
}
