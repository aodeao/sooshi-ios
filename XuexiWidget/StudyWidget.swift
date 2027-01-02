import SwiftUI
import WidgetKit
import ActivityKit

/* 灵动岛 / 锁屏实时活动：上面写正在做什么、做的是哪一套，中间进度条，
   点它回到 App。logo 用代码画的同一套几何（不依赖图片资源，避免缺图出灰块）。 */

struct StudyLiveWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyActivityAttributes.self) { context in
            /* 锁屏 / 通知中心样式 */
            HStack(spacing: 12) {
                LogoBadge(size: 28)
                VStack(alignment: .leading, spacing: 6) {
                    Text(headline(context))
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1)
                    Text(context.state.title)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    ProgressView(value: ratio(context))
                        .tint(.indigo)
                    Text(progressText(context))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .activityBackgroundTint(Color(white: 0.06))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    /* logo 贴左上角 */
                    LogoBadge(size: 34)
                        .padding(.leading, 4)
                        .padding(.bottom, 8)
                }
                DynamicIslandExpandedRegion(.center) {
                    /* 只留套名一行，把行高省给下面，避免底边被裁 */
                    Text(headline(context))
                        .font(.system(size: 17, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 8) {
                        ProgressView(value: ratio(context))
                            .tint(.indigo)
                            .scaleEffect(x: 1, y: 1.6, anchor: .center)
                        /* 左边是做题/背题状态，右边是进度 */
                        HStack(spacing: 8) {
                            Text(context.state.title)
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(progressText(context))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 3)
                    .padding(.bottom, 4)
                }
            } compactLeading: {
                LogoBadge(size: 16)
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
        context.state.deck.isEmpty ? context.state.title : context.state.deck
    }

    private func ratio(_ context: ActivityViewContext<StudyActivityAttributes>) -> Double {
        let total = max(context.state.total, 1)
        return min(1, max(0, Double(context.state.done) / Double(total)))
    }

    private func progressText(_ context: ActivityViewContext<StudyActivityAttributes>) -> String {
        "\(context.state.done) / \(max(context.state.total, 1)) 题"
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
