import SwiftUI
import WidgetKit
import ActivityKit

struct StudyLiveWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyActivityAttributes.self) { context in
            HStack(spacing: 12) {
                Text(context.state.icon).font(.system(size: 24))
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
                    Text(context.state.icon).font(.system(size: 20))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.done)/\(context.state.total)")
                        .font(.system(size: 13, weight: .semibold))
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title).font(.system(size: 14, weight: .semibold))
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
                Text(context.state.icon).font(.system(size: 13))
            } compactTrailing: {
                Text("\(context.state.done)/\(context.state.total)")
                    .font(.system(size: 12, weight: .semibold))
            } minimal: {
                Text(context.state.icon).font(.system(size: 13))
            }
            .keylineTint(.indigo)
        }
    }
}

@main
struct XuexiWidgets: WidgetBundle {
    var body: some Widget {
        StudyLiveWidget()
    }
}
