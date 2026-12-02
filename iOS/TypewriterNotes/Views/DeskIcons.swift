import SwiftUI

enum DeskIconKind {
    case notes, options, keyboard, sound, mute, back, plus, search, delete, shift, erase, carriageReturn, lamp
}

struct DeskIconView: View {
    let kind: DeskIconKind
    var size: CGFloat = 22
    var color: Color = DeskStyle.cream

    var body: some View {
        Canvas { context, canvasSize in
            let scale = min(canvasSize.width, canvasSize.height) / 24.0
            var strokeStyle = StrokeStyle(lineWidth: 1.65 * scale, lineCap: .round, lineJoin: .round)
            var path = Path()

            switch kind {
            case .notes:
                path.addRoundedRect(in: CGRect(x: 4 * scale, y: 5 * scale, width: 12 * scale, height: 15 * scale),
                                    cornerSize: CGSize(width: 2 * scale, height: 2 * scale))
                path.move(to: CGPoint(x: 8 * scale, y: 10 * scale))
                path.addLine(to: CGPoint(x: 12 * scale, y: 10 * scale))
                path.move(to: CGPoint(x: 8 * scale, y: 14 * scale))
                path.addLine(to: CGPoint(x: 12 * scale, y: 14 * scale))
                path.move(to: CGPoint(x: 9 * scale, y: 3 * scale))
                path.addLine(to: CGPoint(x: 18 * scale, y: 3 * scale))
                path.addLine(to: CGPoint(x: 20 * scale, y: 5 * scale))
                path.addLine(to: CGPoint(x: 20 * scale, y: 16 * scale))

            case .options:
                for y in [6.0, 12.0, 18.0] {
                    path.move(to: CGPoint(x: 4 * scale, y: y * scale))
                    path.addLine(to: CGPoint(x: 20 * scale, y: y * scale))
                }
                path.move(to: CGPoint(x: 9 * scale, y: 3.5 * scale))
                path.addLine(to: CGPoint(x: 9 * scale, y: 8.5 * scale))
                path.move(to: CGPoint(x: 15 * scale, y: 9.5 * scale))
                path.addLine(to: CGPoint(x: 15 * scale, y: 14.5 * scale))
                path.move(to: CGPoint(x: 10 * scale, y: 15.5 * scale))
                path.addLine(to: CGPoint(x: 10 * scale, y: 20.5 * scale))

            case .keyboard:
                path.addRoundedRect(in: CGRect(x: 2 * scale, y: 5.5 * scale, width: 20 * scale, height: 13 * scale),
                                    cornerSize: CGSize(width: 2 * scale, height: 2 * scale))
                for x in [6.0, 11.5, 17.0] {
                    path.move(to: CGPoint(x: x * scale, y: 10 * scale))
                    path.addLine(to: CGPoint(x: (x + 1.0) * scale, y: 10 * scale))
                }
                path.move(to: CGPoint(x: 8 * scale, y: 14 * scale))
                path.addLine(to: CGPoint(x: 16 * scale, y: 14 * scale))

            case .sound:
                path.move(to: CGPoint(x: 3 * scale, y: 9 * scale))
                path.addLine(to: CGPoint(x: 6.5 * scale, y: 9 * scale))
                path.addLine(to: CGPoint(x: 11 * scale, y: 5 * scale))
                path.addLine(to: CGPoint(x: 11 * scale, y: 19 * scale))
                path.addLine(to: CGPoint(x: 6.5 * scale, y: 15 * scale))
                path.addLine(to: CGPoint(x: 3 * scale, y: 15 * scale))
                path.closeSubpath()
                path.addArc(center: CGPoint(x: 12 * scale, y: 12 * scale), radius: 5 * scale,
                            startAngle: .degrees(-45), endAngle: .degrees(45), clockwise: false)
                path.addArc(center: CGPoint(x: 12 * scale, y: 12 * scale), radius: 8.5 * scale,
                            startAngle: .degrees(-48), endAngle: .degrees(48), clockwise: false)

            case .mute:
                path.move(to: CGPoint(x: 3 * scale, y: 9 * scale))
                path.addLine(to: CGPoint(x: 6.5 * scale, y: 9 * scale))
                path.addLine(to: CGPoint(x: 11 * scale, y: 5 * scale))
                path.addLine(to: CGPoint(x: 11 * scale, y: 19 * scale))
                path.addLine(to: CGPoint(x: 6.5 * scale, y: 15 * scale))
                path.addLine(to: CGPoint(x: 3 * scale, y: 15 * scale))
                path.closeSubpath()
                path.move(to: CGPoint(x: 15 * scale, y: 9 * scale))
                path.addLine(to: CGPoint(x: 21 * scale, y: 15 * scale))
                path.move(to: CGPoint(x: 21 * scale, y: 9 * scale))
                path.addLine(to: CGPoint(x: 15 * scale, y: 15 * scale))

            case .back:
                path.move(to: CGPoint(x: 11 * scale, y: 5 * scale))
                path.addLine(to: CGPoint(x: 4 * scale, y: 12 * scale))
                path.addLine(to: CGPoint(x: 11 * scale, y: 19 * scale))
                path.move(to: CGPoint(x: 4 * scale, y: 12 * scale))
                path.addLine(to: CGPoint(x: 20 * scale, y: 12 * scale))

            case .plus:
                path.move(to: CGPoint(x: 12 * scale, y: 4 * scale))
                path.addLine(to: CGPoint(x: 12 * scale, y: 20 * scale))
                path.move(to: CGPoint(x: 4 * scale, y: 12 * scale))
                path.addLine(to: CGPoint(x: 20 * scale, y: 12 * scale))

            case .search:
                path.addEllipse(in: CGRect(x: 4.5 * scale, y: 4.5 * scale, width: 11 * scale, height: 11 * scale))
                path.move(to: CGPoint(x: 14 * scale, y: 14 * scale))
                path.addLine(to: CGPoint(x: 20 * scale, y: 20 * scale))

            case .delete:
                path.move(to: CGPoint(x: 4 * scale, y: 7 * scale))
                path.addLine(to: CGPoint(x: 20 * scale, y: 7 * scale))
                path.move(to: CGPoint(x: 6 * scale, y: 7 * scale))
                path.addLine(to: CGPoint(x: 7 * scale, y: 21 * scale))
                path.addLine(to: CGPoint(x: 17 * scale, y: 21 * scale))
                path.addLine(to: CGPoint(x: 18 * scale, y: 7 * scale))
                path.move(to: CGPoint(x: 9 * scale, y: 7 * scale))
                path.addLine(to: CGPoint(x: 9 * scale, y: 4 * scale))
                path.addLine(to: CGPoint(x: 15 * scale, y: 4 * scale))
                path.addLine(to: CGPoint(x: 15 * scale, y: 7 * scale))

            case .shift:
                path.move(to: CGPoint(x: 4 * scale, y: 13 * scale))
                path.addLine(to: CGPoint(x: 12 * scale, y: 5 * scale))
                path.addLine(to: CGPoint(x: 20 * scale, y: 13 * scale))
                path.addLine(to: CGPoint(x: 16 * scale, y: 13 * scale))
                path.addLine(to: CGPoint(x: 16 * scale, y: 19 * scale))
                path.addLine(to: CGPoint(x: 8 * scale, y: 19 * scale))
                path.addLine(to: CGPoint(x: 8 * scale, y: 13 * scale))
                path.closeSubpath()

            case .erase:
                path.move(to: CGPoint(x: 3 * scale, y: 12 * scale))
                path.addLine(to: CGPoint(x: 9 * scale, y: 6 * scale))
                path.addLine(to: CGPoint(x: 21 * scale, y: 6 * scale))
                path.addLine(to: CGPoint(x: 21 * scale, y: 18 * scale))
                path.addLine(to: CGPoint(x: 9 * scale, y: 18 * scale))
                path.closeSubpath()
                path.move(to: CGPoint(x: 12 * scale, y: 10 * scale))
                path.addLine(to: CGPoint(x: 17 * scale, y: 14 * scale))
                path.move(to: CGPoint(x: 17 * scale, y: 10 * scale))
                path.addLine(to: CGPoint(x: 12 * scale, y: 14 * scale))

            case .carriageReturn:
                path.move(to: CGPoint(x: 19 * scale, y: 6 * scale))
                path.addLine(to: CGPoint(x: 19 * scale, y: 15 * scale))
                path.addLine(to: CGPoint(x: 5 * scale, y: 15 * scale))
                path.move(to: CGPoint(x: 9 * scale, y: 11 * scale))
                path.addLine(to: CGPoint(x: 5 * scale, y: 15 * scale))
                path.addLine(to: CGPoint(x: 9 * scale, y: 19 * scale))

            case .lamp:
                path.move(to: CGPoint(x: 6 * scale, y: 14 * scale))
                path.addLine(to: CGPoint(x: 9 * scale, y: 5 * scale))
                path.addLine(to: CGPoint(x: 15 * scale, y: 5 * scale))
                path.addLine(to: CGPoint(x: 18 * scale, y: 14 * scale))
                path.closeSubpath()
                path.move(to: CGPoint(x: 12 * scale, y: 14 * scale))
                path.addLine(to: CGPoint(x: 12 * scale, y: 19 * scale))
                path.move(to: CGPoint(x: 7 * scale, y: 19 * scale))
                path.addLine(to: CGPoint(x: 17 * scale, y: 19 * scale))
                path.move(to: CGPoint(x: 18 * scale, y: 14 * scale))
                path.addLine(to: CGPoint(x: 18 * scale, y: 17 * scale))
            }

            context.stroke(path, with: .color(color), style: strokeStyle)
            _ = strokeStyle
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
