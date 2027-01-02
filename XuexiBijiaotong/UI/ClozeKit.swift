import SwiftUI

/* 三个共用件：原生玻璃圆形返回键、贴在返回键下面的确认浮层、句中挖空的流式排版。 */

// MARK: - 玻璃圆形返回键

struct GlassBackButton: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.primary)
                .frame(width: 38, height: 38)
                .modifier(GlassCircleSurface())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("返回")
    }
}

struct GlassCircleSurface: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: Circle())
        } else {
            content
                .background(Theme.surface, in: Circle())
                .overlay(Circle().strokeBorder(Theme.line, lineWidth: 1))
        }
    }
}

// MARK: - 页面顶部：返回键 + 一条进度条

struct QuizTopBar: View {
    var title: String
    var progress: Double
    var total: Double
    var langTag: String? = nil
    var trailing: AnyView? = nil
    var onBack: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                GlassBackButton(action: onBack)

                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.text)

                if let langTag {
                    TagChip(text: langTag, tint: Theme.accent, bg: Theme.accentSoft)
                }

                Spacer()

                if let trailing {
                    trailing
                }
            }

            ProgressView(value: max(0, min(progress, total)), total: max(total, 1))
                .tint(Theme.primary)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 2)
    }
}

// MARK: - 返回确认浮层（挂在返回键下面，不是从底部弹）

struct BackConfirmBubble: View {
    var text: String
    var confirmTitle: String = "放弃并返回"
    var onConfirm: () -> Void
    var onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button(action: onCancel) {
                    Text("继续做")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.primary)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Theme.primarySoft, in: Capsule())
                }
                .buttonStyle(.plain)

                Button(action: onConfirm) {
                    Text(confirmTitle)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Theme.danger, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(width: 252, alignment: .leading)
        .modifier(GlassBubbleSurface())
    }
}

/// 真正的水果玻璃：iOS 26 用原生 glassEffect，老系统回落磨砂 + 描边
struct GlassBubbleSurface: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: .black.opacity(0.20), radius: 20, y: 8)
        } else {
            content
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Theme.line, lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.18), radius: 18, y: 8)
        }
    }
}

extension View {
    /// 弹在返回键正下方（左上角对齐），点空白处收起
    func backBubble(_ isShowing: Binding<Bool>, text: String, onConfirm: @escaping () -> Void) -> some View {
        overlay {
            if isShowing.wrappedValue {
                ZStack(alignment: .topLeading) {
                    Color.black.opacity(0.06)
                        .ignoresSafeArea()
                        .onTapGesture { isShowing.wrappedValue = false }

                    BackConfirmBubble(text: text,
                                      onConfirm: {
                                          isShowing.wrappedValue = false
                                          onConfirm()
                                      },
                                      onCancel: { isShowing.wrappedValue = false })
                        .padding(.leading, 16)
                        .padding(.top, 56)
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .topLeading)))
            }
        }
    }
}

// MARK: - 流式排版（把输入框真正嵌进句子）

struct FlowLayout: Layout {
    var spacing: CGFloat = 0
    var lineSpacing: CGFloat = 9

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0

        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0

        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            sub.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}

// MARK: - 句中挖空

struct ClozeInlineStem: View {
    let segments: [String]
    let values: [String]
    let locked: Bool
    var onChange: (Int, String) -> Void

    var body: some View {
        FlowLayout(spacing: 0, lineSpacing: 8) {
            ForEach(Array(segments.enumerated()), id: \.offset) { segIndex, segment in
                ForEach(Array(tokens(segment).enumerated()), id: \.offset) { _, token in
                    Text(token)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .fixedSize()
                }

                if segIndex < segments.count - 1 {
                    inlineField(index: segIndex)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func inlineField(index: Int) -> some View {
        TextField("", text: Binding(
            get: { index < values.count ? values[index] : "" },
            set: { onChange(index, $0) }
        ))
        .font(.system(size: 15, weight: .semibold))
        .multilineTextAlignment(.center)
        .frame(width: 78, height: 28)
        .background(Theme.primarySoft.opacity(0.7), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Theme.primary.opacity(0.55))
                .frame(height: 1.5)
        }
        .disabled(locked)
    }

    /// 中文逐字、英文按词，让句子该在哪换行就在哪换行
    private func tokens(_ text: String) -> [String] {
        var out: [String] = []
        var buffer = ""

        for ch in text {
            let ascii = ch.unicodeScalars.allSatisfy { $0.value < 128 }
            if ascii && (ch.isLetter || ch.isNumber || ch == "'" || ch == "-") {
                buffer.append(ch)
                continue
            }
            if !buffer.isEmpty { out.append(buffer); buffer = "" }
            out.append(String(ch))
        }
        if !buffer.isEmpty { out.append(buffer) }
        return out
    }
}

// MARK: - 小问分组（答题卡、结果页共用）

struct QuizGroup: Identifiable {
    let id: String
    let title: String
    let indexes: [Int]
}

enum QuizGrouping {
    /// 同一篇文章 / 同一个大题归到一组，组标题用「第一小问」这种说法
    static func groups(items: [(numLabel: String, section: String, passage: String, type: String)]) -> [QuizGroup] {
        var order: [String] = []
        var buckets: [String: [Int]] = [:]

        for (index, item) in items.enumerated() {
            let key = groupKey(item.section, item.passage)
            if buckets[key] == nil {
                order.append(key)
                buckets[key] = []
            }
            buckets[key]?.append(index)
        }

        return order.enumerated().map { pair in
            let key = pair.element
            let title: String
            if let first = buckets[key]?.first, first < items.count, !items[first].section.isEmpty {
                title = items[first].section
            } else if let first = buckets[key]?.first, first < items.count, !items[first].passage.isEmpty {
                title = "同一篇材料"
            } else {
                title = "第 \(pair.offset + 1) 组"
            }
            return QuizGroup(id: key, title: title, indexes: buckets[key] ?? [])
        }
    }

    static func groupKey(_ section: String, _ passage: String) -> String {
        if !passage.isEmpty {
            let head = String(passage.prefix(24))
            return "p:" + head
        }
        if !section.isEmpty { return "s:" + section }
        return "solo"
    }
}
