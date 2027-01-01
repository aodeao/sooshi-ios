import SwiftUI

/* 全站统一的圆形返回键：iOS 26 用原生液态玻璃圆钮，老系统回落成白圆 + 细描边。
   所有页面都换成这个，别再手搓胶囊返回。 */
struct LiquidBackButton: View {
    var size: CGFloat = 40
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if #available(iOS 26.0, *) {
                    Circle()
                        .fill(Color.clear)
                        .frame(width: size, height: size)
                        .glassEffect(.regular, in: Circle())
                } else {
                    Circle()
                        .fill(Theme.surface)
                        .frame(width: size, height: size)
                        .overlay(Circle().strokeBorder(Theme.line, lineWidth: 1))
                        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
                }

                Image(systemName: "chevron.left")
                    .font(.system(size: size * 0.38, weight: .semibold))
                    .foregroundStyle(Theme.primary)
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }
}
