import SwiftUI
import WidgetKit
import ActivityKit

struct StudyLiveWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyActivityAttributes.self) { context in
            HStack(spacing: 12) {
                AppLogoView(size: 26)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(context.state.title).font(.system(size: 15, weight: .semibold))
                        Spacer()
                        Text("\(context.state.done)/\(context.state.total)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                    ProgressView(value: Double(context.state.done),
                                 total: Double(max(context.state.total, 1)))
                        .tint(.indigo)
                    if !context.state.deck.isEmpty {
                        Text(context.state.deck)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            .padding(14)
            .activityBackgroundTint(Color(white: 0.06))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    AppLogoView(size: 22)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.done)/\(context.state.total)")
                        .font(.system(size: 13, weight: .semibold))
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 1) {
                        /* 正在做/背的是哪一套 */
                        Text(context.state.deck.isEmpty ? context.state.title : context.state.deck)
                            .font(.system(size: 14, weight: .semibold))
                            .lineLimit(1)
                        Text(context.state.title)
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 5) {
                        ProgressView(value: Double(context.state.done),
                                     total: Double(max(context.state.total, 1)))
                            .tint(.indigo)
                        if !context.state.deck.isEmpty {
                            Text(context.state.deck)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            } compactLeading: {
                AppLogoView(size: 16)
            } compactTrailing: {
                Text("\(context.state.done)/\(context.state.total)")
                    .font(.system(size: 12, weight: .semibold))
            } minimal: {
                AppLogoView(size: 16)
            }
            .keylineTint(.indigo)
        }
    }
}


/* 灵动岛和锁屏上显示 App 自己的图标，不用 emoji */
struct AppLogoView: View {
    var size: CGFloat
    var body: some View {
        Image("AppLogo")
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
    }
}

@main
struct XuexiWidgets: WidgetBundle {
    var body: some Widget {
        StudyLiveWidget()
    }
}
