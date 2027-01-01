import Foundation
import Network

/* 用系统网络框架盯住连通性：断网时界面提示「用本地缓存」，别一直转圈 */
final class NetworkMonitor: ObservableObject {
    static let shared = NetworkMonitor()

    @Published private(set) var online = true
    @Published private(set) var expensive = false

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.aoder.xuexi.network")

    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let satisfied = path.status == .satisfied
            let isExpensive = path.isExpensive
            DispatchQueue.main.async {
                self?.online = satisfied
                self?.expensive = isExpensive
            }
        }
        monitor.start(queue: queue)
    }
}
