import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

/* 灵动岛 / 锁屏实时活动：做题、背题、口语练习时挂一个，
   上面写正在干什么 + 进度条，点它回到 App。
   10 分钟没有任何进度变化就自动收起，不会一直挂在岛上。 */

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
@available(iOS 16.2, *)
enum StudyLive {
    /// 空闲多久自动结束（秒）
    private static let idleSeconds: UInt64 = 10 * 60
    private static var idleTask: Task<Void, Never>?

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
            scheduleIdleEnd(kind: kind)
        }
    }

    static func update(done: Int, total: Int) {
        Task {
            var kinds: [String] = []
            for act in Activity<StudyActivityAttributes>.activities {
                var state = act.content.state
                state.done = max(0, done)
                state.total = max(total, 1)
                await act.update(using: state)
                kinds.append(act.attributes.kind)
            }
            /* 有动作就把 10 分钟重新计时，做着题不会中途消失 */
            for kind in kinds { scheduleIdleEnd(kind: kind) }
        }
    }

    static func end(kind: String) {
        idleTask?.cancel()
        idleTask = nil
        Task {
            for act in Activity<StudyActivityAttributes>.activities where act.attributes.kind == kind {
                await act.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    /// 10 分钟内没有进度更新就自动结束灵动岛
    private static func scheduleIdleEnd(kind: String) {
        idleTask?.cancel()
        idleTask = Task {
            try? await Task.sleep(nanoseconds: idleSeconds * 1_000_000_000)
            if Task.isCancelled { return }
            for act in Activity<StudyActivityAttributes>.activities where act.attributes.kind == kind {
                await act.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
#endif
