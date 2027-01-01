import SwiftUI

/* 设计语言与网页端共用一套 token：主色 #5B5BD6、强调绿 #059669、危险红 #DC2626、
   文字 #16182B / 次要 #6B7280、卡片白底 + 极淡描边。深色模式给对应的暗值，
   这样 iOS 跟网页、Windows 端看着是同一个产品，只有控件材质交给系统玻璃。 */

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}

extension Color {
    init(hex: UInt32) { self.init(UIColor(hex: hex)) }

    static func dual(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { trait in
            UIColor(hex: trait.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

enum Theme {
    static let primary = Color(hex: 0x5B5BD6)
    static let primaryDark = Color(hex: 0x4747C2)
    static let primarySoft = Color.dual(0xEEEEFC, 0x27284D)
    static let accent = Color(hex: 0x059669)
    static let accentSoft = Color.dual(0xECFDF5, 0x12352A)
    static let danger = Color(hex: 0xDC2626)
    static let dangerSoft = Color.dual(0xFEF2F2, 0x3A1E1E)

    static let text = Color.dual(0x16182B, 0xF1F2F8)
    static let muted = Color.dual(0x6B7280, 0x969CB0)
    static let surface = Color.dual(0xFFFFFF, 0x171829)
    static let surface2 = Color.dual(0xF8FAFC, 0x1E1F34)
    static let line = Color.dual(0xE7E8F0, 0x2C2D44)
    static let bg = Color.dual(0xF6F7FB, 0x0C0D16)

    static let radius: CGFloat = 20
    static let radiusLG: CGFloat = 14
    static let radiusMD: CGFloat = 12
    static let radiusSM: CGFloat = 8
    static let radiusPill: CGFloat = 999

    static var grad: LinearGradient {
        LinearGradient(colors: [Color(hex: 0x5B5BD6), Color(hex: 0x6C5CE7), Color(hex: 0x7F6DF2)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/* 外观主题：跟网页 settings.html 那三档一致（亮色 / 暗色 / 随时间）。
   iOS 跟不了「随时间」的自动换，这里 auto 就交给系统（跟随系统深浅色）。 */
enum ThemeMode: String, CaseIterable, Identifiable {
    case auto, light, dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .auto: return "跟随系统"
        case .light: return "亮色"
        case .dark: return "暗色"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .auto: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    static var stored: ThemeMode {
        ThemeMode(rawValue: UserDefaults.standard.string(forKey: "theme.mode") ?? "auto") ?? .auto
    }

    func save() {
        UserDefaults.standard.set(rawValue, forKey: "theme.mode")
    }
}
