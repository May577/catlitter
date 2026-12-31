import SwiftUI
import UIKit

/// 把彩色 Emoji 渲染成 UIImage，供 TabBar 这类只收 Image 的位置使用。
/// 一律 alwaysOriginal，避免被渲染成单色模板图。
enum EmojiIcon {
    static let poop: UIImage = render("💩", size: CGSize(width: 30, height: 30), fontSize: 23)

    static func render(_ emoji: String, size: CGSize, fontSize: CGFloat) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { _ in
            let text = emoji as NSString
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: fontSize)
            ]
            let bounds = text.size(withAttributes: attributes)
            text.draw(at: CGPoint(x: (size.width - bounds.width) / 2,
                                  y: (size.height - bounds.height) / 2),
                      withAttributes: attributes)
        }
        return image.withRenderingMode(.alwaysOriginal)
    }
}
