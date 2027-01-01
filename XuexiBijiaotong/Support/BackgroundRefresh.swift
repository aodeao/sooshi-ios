import BackgroundTasks
import Foundation

/* 后台刷新：系统空闲时给 30 秒左右跑一次同步，和 Windows 版开的「启动就同步」是同一个意思。
   注册必须在 App 启动阶段完成，调度每次跑完再排下一次。 */
enum BackgroundRefresh {
    static let identifier = "com.aoder.xuexi.sync"

    static func register(app: AppState) {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: nil) { task in
            guard let refresh = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            schedule()

            let job = Task { @MainActor in
                await app.backgroundSync()
            }
            refresh.expirationHandler = { job.cancel() }
            Task {
                _ = await job.value
                refresh.setTaskCompleted(success: true)
            }
        }
    }

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 20 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }
}
