import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

/* 灵动岛 / 锁屏实时活动：做题、背题、口语练习时挂一个，
   上面写正在干什么 + 进度条，点它回到 App。 */

struct StudyActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var title: String
        var icon: String
        var deck: String
        var done: Int
        var total: Int
    }

    var kind: String
}

#if canImport(ActivityKit)
@available(iOS 16.1, *)
enum StudyLive {
    static func start(kind: String, title: String, icon: String, total: Int, deck: String = "") {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let state = StudyActivityAttributes.ContentState(title: title, icon: icon, deck: deck,
                                                         done: 0, total: max(total, 1))
        Task {
            for old in Activity<StudyActivityAttributes>.activities where old.attributes.kind == kind {
                await old.end(nil, dismissalPolicy: .immediate)
            }
            _ = try? Activity.request(attributes: StudyActivityAttributes(kind: kind),
                                      contentState: state,
                                      pushType: nil)
        }
    }

    static func update(done: Int, total: Int) {
        Task {
            for act in Activity<StudyActivityAttributes>.activities {
                var state = act.content.state
                state.done = max(0, done)
                state.total = max(total, 1)
                await act.update(using: state)
            }
        }
    }

    static func end(kind: String) {
        Task {
            for act in Activity<StudyActivityAttributes>.activities where act.attributes.kind == kind {
                await act.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
#endif
