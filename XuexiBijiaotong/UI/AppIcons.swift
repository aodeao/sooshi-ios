import SwiftUI
import UIKit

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
    case home          // 底栏：首页
    case user          // 底栏 / 我的：人
    case subject       // 科目：文件夹（装多份卷的容器）
    case paperDoc      // 试卷 / 习题集：单张折角纸 + 题线
    case file          // 云盘：其他文件（空折角纸）
    case doc           // Word：折角纸 + 三行字
    case pdf           // PDF：折角纸 + 字母 P
    case sheet         // Excel：折角纸 + 表格
    case slide         // PPT：折角纸 + 播放三角
    case code          // JSON / HTML：折角纸 + 尖括号
    case text          // TXT / MD：折角纸 + 两行字
    case video         // 视频：胶片 + 播放三角
    case audio         // 音频：双八分音符
    case zip           // 压缩包：折角纸 + 拉链
    case image         // 图片：相框 + 山与日
    case streak        // 连续学习：火苗（带内焰）
    case days          // 累计学习天数：日历 + 勾
    case wrongCount    // 错题总数：圆 + 叉
    case dueReview     // 今日待复习：沙漏
    case aiJudge       // AI 判题与解析：四角星 + 小星
    case account       // 账户设置：盾牌 + 勾
    case editProfile   // 编辑资料：笔 + 底线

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

        case .home:
            return [
                line([(3.6, 10.4), (12, 3.6), (20.4, 10.4)]),
                line([(5.6, 9.2), (5.6, 19.2), (18.4, 19.2), (18.4, 9.2)]),
                line([(9.8, 19.2), (9.8, 13.4), (14.2, 13.4), (14.2, 19.2)])
            ]

        case .user:
            return [
                circle(12, 8.6, 3.6),
                arc(center: (12, 20.4), radius: 7.2, from: 180, to: 360)
            ]

        case .subject:
            return [line([(2.8, 20.0), (2.8, 7.2), (9.0, 7.2), (11.2, 9.6), (21.2, 9.6), (21.2, 20.0)], closed: true)]

        case .paperDoc:
            return [
                line([(5.0, 3.0), (13.6, 3.0), (18.6, 8.0), (18.6, 21.0), (5.0, 21.0)], closed: true),
                line([(13.6, 3.0), (13.6, 8.0), (18.6, 8.0)]),
                line([(8.5, 4.8), (8.5, 21.0)]),
                line([(11.2, 12.4), (15.6, 12.4)]),
                line([(11.2, 15.8), (15.6, 15.8)]),
                line([(11.2, 19.2), (14.2, 19.2)])
            ]

        case .file:
            return [
                line([(6.2, 2.6), (14.4, 2.6), (18.8, 7.0), (18.8, 21.4), (6.2, 21.4)], closed: true),
                line([(14.4, 2.6), (14.4, 7.0), (18.8, 7.0)])
            ]

        case .doc:
            return sheetPaper + [
                line([(9.2, 12.6), (15.8, 12.6)]),
                line([(9.2, 15.8), (15.8, 15.8)]),
                line([(9.2, 19.0), (13.2, 19.0)])
            ]

        case .pdf:
            return sheetPaper + [
                line([(9.8, 19.6), (9.8, 11.4), (11.8, 11.4)]),
                arc(center: (11.8, 13.6), radius: 2.2, from: 270, to: 90)
            ]

        case .sheet:
            return sheetPaper + [
                roundRect(8.6, 11.8, 7.0, 7.6, 1.0),
                line([(8.6, 15.6), (15.6, 15.6)]),
                line([(12.1, 11.8), (12.1, 19.4)])
            ]

        case .slide:
            return sheetPaper + [
                line([(10.2, 11.8), (16.2, 15.2), (10.2, 18.6)], closed: true)
            ]

        case .code:
            return sheetPaper + [
                line([(12.2, 11.2), (9.0, 14.8), (12.2, 18.4)]),
                line([(14.6, 11.2), (17.8, 14.8), (14.6, 18.4)])
            ]

        case .text:
            return [
                line([(5.4, 3.0), (18.6, 3.0), (18.6, 21.0), (5.4, 21.0)], closed: true),
                line([(8.0, 8.4), (16.0, 8.4)]),
                line([(8.0, 12.0), (16.0, 12.0)]),
                line([(8.0, 15.6), (13.4, 15.6)]),
                line([(8.0, 19.2), (11.4, 19.2)])
            ]

        case .image:
            return [
                roundRect(2.8, 4.6, 18.4, 14.4, 2.4),
                circle(8.6, 9.6, 1.9),
                line([(4.2, 18.2), (10.2, 12.4), (13.4, 15.6), (16.6, 11.8), (20.4, 16.2)])
            ]

        case .video:
            var v: [Path] = [roundRect(2.6, 6.0, 18.8, 12.0, 2.2)]
            for y in [9.0, 12.0, 15.0] as [CGFloat] {
                v.append(line([(5.4, y), (5.4, y + 1.8)]))
                v.append(line([(18.6, y), (18.6, y + 1.8)]))
            }
            v.append(line([(10.2, 9.6), (15.2, 12.0), (10.2, 14.4)], closed: true))
            return v

        case .audio:
            var tone = Path()
            tone.move(to: CGPoint(x: 11.3, y: 17.2))
            tone.addLine(to: CGPoint(x: 11.3, y: 6.8))
            tone.addQuadCurve(to: CGPoint(x: 16.2, y: 8.8), control: CGPoint(x: 15.0, y: 6.2))
            tone.addLine(to: CGPoint(x: 16.2, y: 12.8))
            return [tone]

        case .zip:
            return sheetPaper + [
                line([(12.5, 3.2), (12.5, 21.0)]),
                line([(10.9, 6.4), (14.1, 6.4)]),
                line([(10.9, 9.2), (14.1, 9.2)]),
                line([(10.9, 12.0), (14.1, 12.0)]),
                roundRect(10.5, 14.6, 4.0, 4.0, 1.0)
            ]

        case .streak:
            var flame = Path()
            flame.move(to: CGPoint(x: 12, y: 2.6))
            flame.addQuadCurve(to: CGPoint(x: 16.0, y: 8.4), control: CGPoint(x: 14.6, y: 5.6))
            flame.addQuadCurve(to: CGPoint(x: 15.6, y: 11.8), control: CGPoint(x: 18.4, y: 10.2))
            flame.addQuadCurve(to: CGPoint(x: 17.2, y: 16.6), control: CGPoint(x: 18.6, y: 14.6))
            flame.addQuadCurve(to: CGPoint(x: 12, y: 21.2), control: CGPoint(x: 16.2, y: 19.8))
            flame.addQuadCurve(to: CGPoint(x: 6.8, y: 16.4), control: CGPoint(x: 8.0, y: 19.8))
            flame.addQuadCurve(to: CGPoint(x: 7.2, y: 10.8), control: CGPoint(x: 5.6, y: 13.4))
            flame.addQuadCurve(to: CGPoint(x: 10.4, y: 8.6), control: CGPoint(x: 8.6, y: 9.4))
            flame.addQuadCurve(to: CGPoint(x: 12, y: 2.6), control: CGPoint(x: 10.0, y: 6.6))
            var core = Path()
            core.move(to: CGPoint(x: 12, y: 11.0))
            core.addQuadCurve(to: CGPoint(x: 12.4, y: 17.6), control: CGPoint(x: 13.6, y: 14.0))
            return [flame, core]

        case .days:
            return [
                roundRect(3.4, 5.4, 17.2, 15.2, 2.6),
                line([(7.8, 2.8), (7.8, 7.2)]),
                line([(16.2, 2.8), (16.2, 7.2)]),
                line([(3.4, 10.0), (20.6, 10.0)]),
                line([(8.4, 15.8), (11.2, 18.4), (16.2, 12.6)])
            ]

        case .wrongCount:
            return [
                circle(12, 12, 8.8),
                line([(8.8, 8.8), (15.2, 15.2)]),
                line([(15.2, 8.8), (8.8, 15.2)])
            ]

        case .dueReview:
            return [
                line([(11.1, 12), (6.4, 20.6), (17.6, 20.6), (12.9, 12), (6.4, 3.4), (17.6, 3.4), (11.1, 12)], closed: true),
                line([(5.2, 3.4), (18.8, 3.4)]),
                line([(5.2, 20.6), (18.8, 20.6)])
            ]

        case .aiJudge:
            return [
                line([(12, 3.0), (14.0, 9.9), (20.8, 12), (14.0, 14.1), (12, 21.0),
                      (10.0, 14.1), (3.2, 12), (10.0, 9.9)], closed: true),
                line([(18.4, 3.0), (19.1, 4.3), (20.4, 5.0), (19.1, 5.7),
                      (18.4, 7.0), (17.7, 5.7), (16.4, 5.0), (17.7, 4.3)], closed: true)
            ]

        case .account:
            return [
                line([(12, 2.8), (19.8, 5.8), (19.8, 12.2), (12, 21.2), (4.2, 12.2), (4.2, 5.8)], closed: true),
                line([(8.8, 11.8), (11.2, 14.4), (15.6, 9.2)])
            ]

        case .editProfile:
            return [
                line([(4.4, 16.0), (6.0, 10.6), (14.2, 2.6), (18.0, 6.4), (9.8, 14.4)], closed: true),
                line([(13.4, 3.6), (17.2, 7.4)]),
                line([(4.4, 20.8), (19.6, 20.8)])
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
        case .audio:
            return [circle(9.2, 17.6, 2.1), circle(14.0, 12.8, 1.9)]
        case .logo:
            return []
        default:
            return []
        }
    }
}

// MARK: - 画的工具

/// 云盘文件图标共用的那张折角纸（Word/PDF/Excel/PPT/代码/文本/压缩包都长在它上面）
private var sheetPaper: [Path] {
    [
        line([(6.2, 2.6), (14.4, 2.6), (18.8, 7.0), (18.8, 21.4), (6.2, 21.4)], closed: true),
        line([(14.4, 2.6), (14.4, 7.0), (18.8, 7.0)])
    ]
}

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

/// 底栏这类只能收 Image 的地方：把手画的 glyph 渲成模板图，选中色自动跟随
extension Glyph {
    func uiImage(_ size: CGFloat = 26, lineWidth: CGFloat = 1.7) -> UIImage {
        let fmt = UIGraphicsImageRendererFormat.default()
        fmt.opaque = false
        let r = UIGraphicsImageRenderer(size: CGSize(width: size, height: size), format: fmt)
        let img = r.image { ctx in
            let cg = ctx.cgContext
            cg.scaleBy(x: size / 24, y: size / 24)
            cg.setStrokeColor(UIColor.black.cgColor)
            cg.setFillColor(UIColor.black.cgColor)
            cg.setLineWidth(lineWidth)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)
            for p in strokes { cg.addPath(p.cgPath); cg.strokePath() }
            for p in fills { cg.addPath(p.cgPath); cg.fillPath() }
        }
        return img.withRenderingMode(.alwaysTemplate)
    }
}
