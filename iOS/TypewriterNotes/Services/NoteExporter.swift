import UIKit
import PDFKit
import CoreText

enum NoteExportError: LocalizedError {
    case emptyNote
    case tooLongForImage
    case writeFailed

    var errorDescription: String? {
        switch self {
        case .emptyNote:
            return "Write something first before exporting."
        case .tooLongForImage:
            return "This note is too long for an image. Choose Export PDF or Print."
        case .writeFailed:
            return "Could not create export file."
        }
    }
}

enum NoteExporter {
    private static let margin: CGFloat = 50
    private static let maxImageHeight: CGFloat = 6000

    static func exportPDF(note: NoteItem, pageSize: ExportPageSize) throws -> URL {
        guard !note.isBlank else { throw NoteExportError.emptyNote }
        let bounds = pageSize.pageRect
        let paper = DeskStyle.paper(at: note.paper)
        let inkColor = DeskStyle.ink(at: note.ink).uiColor
        let textureColor = patternColor(for: paper)

        let titleAttr = attributedTitle(note.title.trimmingCharacters(in: .whitespacesAndNewlines), ink: inkColor)
        let bodyAttr = attributedBody(note.body, ink: inkColor)

        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        let data = renderer.pdfData { context in
            let printableWidth = bounds.width - margin * 2
            let framesetter = CTFramesetterCreateWithAttributedString(bodyAttr)
            var currentIndex: CFIndex = 0
            let totalLength = bodyAttr.length
            var isFirstPage = true

            repeat {
                context.beginPage()
                let cg = context.cgContext

                // Draw textured paper background
                cg.saveGState()
                textureColor.setFill()
                cg.fill(bounds)
                cg.restoreGState()

                var yOffset = margin
                if isFirstPage, let titleAttr {
                    let titleRect = titleAttr.boundingRect(
                        with: CGSize(width: printableWidth, height: .greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        context: nil
                    )
                    titleAttr.draw(with: CGRect(x: margin, y: margin, width: printableWidth, height: ceil(titleRect.height) + 4),
                                   options: [.usesLineFragmentOrigin, .usesFontLeading],
                                   context: nil)
                    yOffset += ceil(titleRect.height) + 22
                }

                let availableHeight = bounds.height - margin - yOffset
                if totalLength > 0 {
                    cg.saveGState()
                    cg.textMatrix = .identity
                    cg.translateBy(x: 0, y: bounds.height)
                    cg.scaleBy(x: 1.0, y: -1.0)

                    let frameRect = CGRect(x: margin, y: margin, width: printableWidth, height: availableHeight)
                    let path = CGPath(rect: frameRect, transform: nil)
                    let frame = CTFramesetterCreateFrame(framesetter, CFRangeMake(currentIndex, 0), path, nil)
                    CTFrameDraw(frame, cg)

                    let visibleRange = CTFrameGetVisibleStringRange(frame)
                    currentIndex += max(1, visibleRange.length)
                    cg.restoreGState()
                }
                isFirstPage = false
            } while currentIndex < totalLength
        }

        let safeName = sanitizedFilename(note.displayTitle)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(safeName).pdf")
        try data.write(to: url, options: .atomic)
        return url
    }

    static func exportPNG(note: NoteItem) throws -> URL {
        guard !note.isBlank else { throw NoteExportError.emptyNote }
        let width: CGFloat = 595
        let printableWidth = width - margin * 2
        let paper = DeskStyle.paper(at: note.paper)
        let inkColor = DeskStyle.ink(at: note.ink).uiColor
        let textureColor = patternColor(for: paper)

        let titleAttr = attributedTitle(note.title.trimmingCharacters(in: .whitespacesAndNewlines), ink: inkColor)
        let bodyAttr = attributedBody(note.body, ink: inkColor)

        var titleHeight: CGFloat = 0
        if let titleAttr {
            titleHeight = ceil(titleAttr.boundingRect(
                with: CGSize(width: printableWidth, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                context: nil
            ).height) + 22
        }

        let bodyHeight = ceil(bodyAttr.boundingRect(
            with: CGSize(width: printableWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        ).height)

        let totalHeight = max(500, margin + titleHeight + bodyHeight + margin)
        if totalHeight > maxImageHeight {
            throw NoteExportError.tooLongForImage
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 2.0
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: totalHeight), format: format)
        let image = renderer.image { ctx in
            let rect = CGRect(x: 0, y: 0, width: width, height: totalHeight)
            textureColor.setFill()
            ctx.fill(rect)

            var y = margin
            if let titleAttr {
                titleAttr.draw(in: CGRect(x: margin, y: y, width: printableWidth, height: titleHeight))
                y += titleHeight
            }
            bodyAttr.draw(in: CGRect(x: margin, y: y, width: printableWidth, height: bodyHeight + 12))
        }

        guard let pngData = image.pngData() else { throw NoteExportError.writeFailed }
        let safeName = sanitizedFilename(note.displayTitle)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(safeName).png")
        try pngData.write(to: url, options: .atomic)
        return url
    }

    @MainActor
    static func printNote(note: NoteItem, pageSize: ExportPageSize) throws {
        let pdfURL = try exportPDF(note: note, pageSize: pageSize)
        let printInfo = UIPrintInfo(dictionary: nil)
        printInfo.jobName = note.displayTitle
        printInfo.outputType = .general

        let controller = UIPrintInteractionController.shared
        controller.printInfo = printInfo
        controller.printingItem = pdfURL
        controller.present(animated: true, completionHandler: nil)
    }

    @MainActor
    static func shareFile(url: URL) {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else { return }

        var topVC = rootVC
        while let presented = topVC.presentedViewController {
            topVC = presented
        }

        let activityVC = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        // Crucial iPad safety to prevent Guideline 2.1 popover crash during Apple App Review
        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = topVC.view
            popover.sourceRect = CGRect(x: topVC.view.bounds.midX, y: topVC.view.bounds.midY, width: 1, height: 1)
            popover.permittedArrowDirections = []
        }
        topVC.present(activityVC, animated: true)
    }

    private static func patternColor(for paper: DeskStyle.PaperChoice) -> UIColor {
        if let image = UIImage(named: paper.textureAsset) {
            return UIColor(patternImage: image)
        }
        return paper.uiColor
    }

    private static func attributedTitle(_ text: String, ink: UIColor) -> NSAttributedString? {
        guard !text.isEmpty else { return nil }
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 4
        return NSAttributedString(string: text, attributes: [
            .font: DeskStyle.serifUIFont(size: 26),
            .foregroundColor: ink,
            .paragraphStyle: style
        ])
    }

    private static func attributedBody(_ text: String, ink: UIColor) -> NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 6
        return NSAttributedString(string: text, attributes: [
            .font: DeskStyle.typewriterUIFont(size: 13.5),
            .foregroundColor: ink,
            .paragraphStyle: style
        ])
    }

    private static func sanitizedFilename(_ raw: String) -> String {
        let invalid = CharacterSet(charactersIn: "\\/:*?\"<>|")
        let cleaned = raw.components(separatedBy: invalid).joined(separator: "_").trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "Untitled_note" : cleaned
    }
}
