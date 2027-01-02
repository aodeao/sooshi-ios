import SwiftUI

/* 手画的图标：24×24 网格、统一 1.7 线宽、圆头圆角连接。
   不用 emoji，也不用系统符号 —— 首页 logo 和每个入口各自一笔一笔画出来，
   这样图标风格跟 App 的玻璃材质、圆角分档是一套的。 */

enum Glyph {
    case logo          // 品牌：摊开的书
    case practice      // 练习：铅笔
    case review        // 背题复习：叠起来的卡片
    case wrongBook     // 错题本：本子 + 叉
    case oral          // 口语练习：话筒
    case classRoom     // e课堂：黑板 + 支架
    case books         // 图书馆：三本横叠
    case service       // 教务系统：证件卡
    case student       // 学生服务：学士帽
    case deck          // 题库 / 习题集：竖本书
    case cloud         // 云盘：云
    case tool          // 小工具：两条滑杆
    case download      // 导出：箭头进托盘
    case share         // 分享：箭头出托盘
    case lock          // 安全：锁

    // MARK: - 描边

    var strokes: [Path] {
        switch self {
        case .logo:
            return [
                line([(12, 6.4), (5.2, 4.6), (5.2, 17.4), (12, 19.2)]),
                line([(12, 6.4), (18.8, 4.6), (18.8, 17.4), (12, 19.2)]),
                line([(12, 6.4), (12, 19.2)]),
                line([(14.2, 9.6), (16.8, 9.6)]),
                line([(14.2, 12.6), (16.8, 12.6)])
            ]

        case .practice:
            return [
                line([(4.4, 19.6), (6.2, 13.2), (15.2, 4.2), (19.8, 8.8), (10.8, 17.8)], closed: true),
                line([(13.0, 6.4), (17.6, 11.0)])
            ]

        case .review:
            return [
                roundRect(3.4, 7.4, 17.2, 13.0, 3.4),
                line([(6.8, 4.8), (17.2, 4.8)]),
                line([(9.4, 2.4), (17.2, 2.4)]),
                line([(7.4, 11.4), (16.6, 11.4)]),
                line([(7.4, 15.2), (13.4, 15.2)])
            ]

        case .wrongBook:
            return [
                roundRect(4.2, 3.4, 15.6, 17.2, 3.2),
                line([(9.4, 9.4), (14.8, 14.8)]),
                line([(14.8, 9.4), (9.4, 14.8)])
            ]

        case .oral:
            return [
                roundRect(8.6, 2.4, 6.8, 10.6, 3.4),
                arc(center: (12, 11.4), radius: 6.6, from: 0, to: 180),
                line([(12, 18.0), (12, 21.2)]),
                line([(8.8, 21.2), (15.2, 21.2)])
            ]

        case .classRoom:
            return [
                roundRect(2.8, 4.2, 18.4, 11.8, 2.4),
                line([(7.2, 16.0), (7.2, 20.6)]),
                line([(16.8, 16.0), (16.8, 20.6)]),
                line([(6.4, 8.2), (14.2, 8.2)]),
                line([(6.4, 12.0), (11.2, 12.0)])
            ]

        case .books:
            return [
                roundRect(4.0, 4.4, 16.0, 3.8, 1.8),
                roundRect(4.0, 10.1, 16.0, 3.8, 1.8),
                roundRect(4.0, 15.8, 11.4, 3.8, 1.8)
            ]

        case .service:
            return [
                roundRect(3.4, 4.2, 17.2, 15.6, 3.0),
                circle(8.6, 10.2, 2.2),
                line([(13.2, 9.2), (17.4, 9.2)]),
                line([(13.2, 13.0), (17.4, 13.0)]),
                line([(6.4, 16.6), (17.4, 16.6)])
            ]

        case .student:
            return [
                line([(2.6, 9.2), (12, 4.4), (21.4, 9.2), (12, 14.0)], closed: true),
                arc(center: (12, 12.4), radius: 7.4, from: 20, to: 160),
                line([(21.4, 9.2), (21.4, 15.2)])
            ]

        case .deck:
            return [
                roundRect(4.4, 3.4, 15.2, 17.2, 3.0),
                line([(9.2, 3.4), (9.2, 20.6)]),
                line([(11.8, 8.2), (16.8, 8.2)]),
                line([(11.8, 12.0), (16.8, 12.0)])
            ]

        case .cloud:
            var p = Path()
            p.move(to: CGPoint(x: 7.8, y: 18.2))
            p.addQuadCurve(to: CGPoint(x: 5.2, y: 12.6), control: CGPoint(x: 4.0, y: 17.2))
            p.addQuadCurve(to: CGPoint(x: 9.4, y: 8.2), control: CGPoint(x: 4.0, y: 8.8))
            p.addQuadCurve(to: CGPoint(x: 15.6, y: 8.8), control: CGPoint(x: 12.0, y: 4.4))
            p.addQuadCurve(to: CGPoint(x: 18.8, y: 12.6), control: CGPoint(x: 19.6, y: 8.4))
            p.addQuadCurve(to: CGPoint(x: 16.2, y: 18.2), control: CGPoint(x: 20.6, y: 15.2))
            p.closeSubpath()
            return [p]

        case .download:
            return [
                line([(12, 3.8), (12, 13.4)]),
                line([(8.4, 9.8), (12, 13.4), (15.6, 9.8)]),
                line([(4.6, 15.0), (4.6, 19.4), (19.4, 19.4), (19.4, 15.0)])
            ]

        case .share:
            return [
                line([(12, 14.2), (12, 4.6)]),
                line([(8.4, 8.2), (12, 4.6), (15.6, 8.2)]),
                line([(4.6, 14.6), (4.6, 19.4), (19.4, 19.4), (19.4, 14.6)])
            ]

        case .lock:
            return [
                roundRect(4.8, 10.4, 19.2, 20.4, 2.6),
                arc(center: (12, 10.6), radius: 4.2, from: 180, to: 360)
            ]

        case .tool:
            return [
                line([(4.4, 8.6), (19.6, 8.6)]),
                line([(4.4, 15.8), (19.6, 15.8)]),
                line([(15.4, 6.0), (15.4, 11.2)]),
                line([(8.6, 13.2), (8.6, 18.4)])
            ]
        }
    }

    // MARK: - 实心小点

    var fills: [Path] {
        switch self {
        case .practice:
            return [circle(6.2, 13.2, 0.9)]
        case .review:
            return []
        case .student:
            return [circle(21.4, 16.4, 1.0)]
        case .tool:
            return [circle(15.4, 8.6, 1.7), circle(8.6, 15.8, 1.7)]
        case .logo:
            return []
        default:
            return []
        }
    }
}

// MARK: - 画的工具

private func line(_ pts: [(CGFloat, CGFloat)], closed: Bool = false) -> Path {
    var p = Path()
    guard let first = pts.first else { return p }
    p.move(to: CGPoint(x: first.0, y: first.1))
    for q in pts.dropFirst() { p.addLine(to: CGPoint(x: q.0, y: q.1)) }
    if closed { p.closeSubpath() }
    return p
}

private func roundRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> Path {
    Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r)
}

private func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
}

private func arc(center: (CGFloat, CGFloat), radius: CGFloat, from: Double, to: Double) -> Path {
    var p = Path()
    p.addArc(center: CGPoint(x: center.0, y: center.1),
             radius: radius,
             startAngle: .degrees(from),
             endAngle: .degrees(to),
             clockwise: false)
    return p
}

// MARK: - 图标视图

struct LineIcon: View {
    let glyph: Glyph
    var size: CGFloat = 22
    var tint: Color = Theme.primaryDark
    var lineWidth: CGFloat = 1.7

    var body: some View {
        ZStack {
            ForEach(Array(glyph.strokes.enumerated()), id: \.offset) { _, path in
                path.stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            }
            ForEach(Array(glyph.fills.enumerated()), id: \.offset) { _, path in
                path.fill(tint)
            }
        }
        .frame(width: 24, height: 24)
        .scaleEffect(size / 24, anchor: .center)
        .frame(width: size, height: size)
    }
}

/// 首页左上角的品牌标：画的书页 + 渐变底，不用图片资源
struct LogoMark: View {
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(LinearGradient(colors: [Theme.primary, Color(hex: 0x7C7CE8)],
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
            LineIcon(glyph: .logo, size: size * 0.62, tint: .white, lineWidth: 1.6)
        }
        .frame(width: size, height: size)
        .shadow(color: Theme.primary.opacity(0.26), radius: 10, x: 0, y: 5)
    }
}
