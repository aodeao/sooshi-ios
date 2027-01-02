import SwiftUI

/* 控件材质：能上系统玻璃就用系统玻璃（iOS 26 Liquid Glass），老系统回落成网页同款白卡。
   结构、间距、字号、颜色一律照网页端来，这样各端是同一个产品，只有"材质"是 Apple 的。 */

struct GlassCard<Content: View>: View {
    var radius: CGFloat = Theme.radius
    var padding: CGFloat = 16
    let content: Content

    init(radius: CGFloat = Theme.radius, padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.radius = radius
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(GlassSurface(shape: shape))
    }
}

private struct GlassSurface<S: Shape>: ViewModifier {
    let shape: S

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content
                .background(Theme.surface, in: shape)
                .overlay(shape.stroke(Theme.line, lineWidth: 1))
                .shadow(color: Color.black.opacity(0.05), radius: 10, y: 4)
        }
    }
}

/// 胶囊按钮的视觉：主按钮实心紫，次按钮玻璃/白卡
struct PillLabel: View {
    let title: String
    var icon: String? = nil
    var prominent: Bool = false
    var small: Bool = false
    var danger: Bool = false

    var body: some View {
        HStack(spacing: 6) {
            if let icon {
                Image(systemName: icon).font(.system(size: small ? 11 : 13, weight: .semibold))
            }
            Text(title)
        }
        .font(.system(size: small ? 13 : 14, weight: .semibold))
        .foregroundStyle(prominent ? Color.white : (danger ? Theme.danger : Theme.text))
        .padding(.horizontal, small ? 12 : 15)
        .padding(.vertical, small ? 7 : 10)
        .modifier(PillSurface(prominent: prominent, danger: danger))
        .contentShape(Capsule())
    }
}

private struct PillSurface: ViewModifier {
    let prominent: Bool
    let danger: Bool

    func body(content: Content) -> some View {
        if prominent {
            content.background(Theme.primary, in: Capsule())
                .shadow(color: Theme.primary.opacity(0.28), radius: 8, y: 3)
        } else if danger {
            content.background(Theme.dangerSoft, in: Capsule())
                .overlay(Capsule().strokeBorder(Theme.danger.opacity(0.25), lineWidth: 1))
        } else if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: Capsule())
        } else {
            content.background(Theme.surface, in: Capsule())
                .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1))
        }
    }
}

struct SectionTitle: View {
    let title: String
    var trailing: String? = nil
    var onTapTrailing: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Theme.text)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.primary)
                    .onTapGesture { onTapTrailing?() }
            }
        }
        .padding(.horizontal, 2)
    }
}

/// 首页/我的 里的数字小卡
struct StatTile: View {
    let label: String
    let value: String
    var suffix: String? = nil

    var body: some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(label)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.muted)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(value)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.text)
                    if let suffix {
                        Text(suffix)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
        }
    }
}

/// 入口小方块（练习 / 背题 / 错题 / 口语 / 海经服务里的那些）
/// 只画样子、不自己包 Button —— 由调用方用 NavigationLink 或 Button 包一层，
/// 否则套在 NavigationLink 里点击会被内层按钮吃掉、跳不进去。
struct EntryTile: View {
    let glyph: Glyph
    let text: String
    var color: Color = Theme.primarySoft
    var tint: Color = Theme.primaryDark

    @Environment(\.colorScheme) private var scheme

    /* 浅色主题：浅底 + 深色字；暗色主题：同色压暗成深底 + 亮字。
       两边都靠 tint 那一系颜色，别用 Theme.text 直接上去，暗色会变成浅底白字看不清。 */
    private var bg: Color {
        scheme == .dark ? color.opacity(0.22) : color
    }
    private var ink: Color {
        scheme == .dark ? Theme.text : tint
    }

    var body: some View {
        VStack(spacing: 9) {
            LineIcon(glyph: glyph, size: 26, tint: ink, lineWidth: 1.8)
            Text(text)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(ink)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .padding(.top, 15)
        .padding(.bottom, 13)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        /* 底色铺满整块按钮，不再是图标底下一个色块 */
        .background(bg, in: RoundedRectangle(cornerRadius: Theme.radiusLG, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.radiusLG, style: .continuous)
            .strokeBorder(ink.opacity(0.16), lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: Theme.radiusLG, style: .continuous))
    }
}

struct TagChip: View {
    let text: String
    var tint: Color = Theme.muted
    var bg: Color = Theme.surface2

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(bg, in: Capsule())
    }
}

extension View {
    /// 页面底色 + 顶部安全区（跟网页 .main 的背景一致）
    func pageBackground() -> some View {
        self.background(Theme.bg.ignoresSafeArea())
    }
}
