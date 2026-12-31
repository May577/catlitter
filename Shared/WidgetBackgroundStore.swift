import Foundation
import UIKit

/// 小组件背景位置。归一化中心点，用于从整屏截图里裁出与桌面组件对应的区域。
public enum WidgetBackgroundPosition: String, CaseIterable, Identifiable {
    case topLeft
    case topRight
    case centerLeft
    case centerRight
    case bottomLeft
    case bottomRight

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .topLeft: return "左上"
        case .topRight: return "右上"
        case .centerLeft: return "左中"
        case .centerRight: return "右中"
        case .bottomLeft: return "左下"
        case .bottomRight: return "右下"
        }
    }

    public var normalizedCenter: CGPoint {
        switch self {
        case .topLeft: return CGPoint(x: 0.28, y: 0.155)
        case .topRight: return CGPoint(x: 0.72, y: 0.155)
        case .centerLeft: return CGPoint(x: 0.28, y: 0.5)
        case .centerRight: return CGPoint(x: 0.72, y: 0.5)
        case .bottomLeft: return CGPoint(x: 0.28, y: 0.845)
        case .bottomRight: return CGPoint(x: 0.72, y: 0.845)
        }
    }
}

/// 小组件透明背景：把截图存进 App Group，widget 侧按位置与尺寸裁剪。
public final class WidgetBackgroundStore {
    public static let shared = WidgetBackgroundStore()

    public static let lightFileName = "widget_bg_light.jpg"
    public static let darkFileName = "widget_bg_dark.jpg"
    public static let positionKey = "catlitter.widgetBackgroundPosition"

    private init() {}

    public static var container: URL {
        if let shared = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: LitterStore.appGroup) {
            return shared
        }
        return URL(fileURLWithPath: NSTemporaryDirectory())
    }

    public static func fileURL(dark: Bool) -> URL {
        container.appendingPathComponent(dark ? darkFileName : lightFileName)
    }

    public var position: WidgetBackgroundPosition {
        get {
            let raw = UserDefaults(suiteName: LitterStore.appGroup)?.string(forKey: Self.positionKey)
            return raw.flatMap(WidgetBackgroundPosition.init(rawValue:)) ?? .topLeft
        }
        set {
            UserDefaults(suiteName: LitterStore.appGroup)?.set(newValue.rawValue, forKey: Self.positionKey)
            WidgetRefresh.poke()
        }
    }

    public func hasImage(dark: Bool) -> Bool {
        FileManager.default.fileExists(atPath: Self.fileURL(dark: dark).path)
    }

    @discardableResult
    public func save(_ image: UIImage, dark: Bool) -> Bool {
        guard let data = image.jpegData(compressionQuality: 0.92) else { return false }
        do {
            try data.write(to: Self.fileURL(dark: dark), options: .atomic)
            WidgetRefresh.poke()
            return true
        } catch {
            return false
        }
    }

    public func load(dark: Bool) -> UIImage? {
        guard let data = try? Data(contentsOf: Self.fileURL(dark: dark)) else { return nil }
        return UIImage(data: data)
    }

    public func clear(dark: Bool) {
        try? FileManager.default.removeItem(at: Self.fileURL(dark: dark))
        WidgetRefresh.poke()
    }

    /// 从整屏截图里裁出组件区域。
    /// - Parameters:
    ///   - aspect: 目标宽高比（small 为 1.0，medium 约 2.06）
    ///   - widthRatio: 组件宽度相对屏幕宽度的比例
    public func cropped(dark: Bool,
                        aspect: CGFloat,
                        widthRatio: CGFloat,
                        position: WidgetBackgroundPosition) -> UIImage? {
        guard let image = load(dark: dark), let cg = image.cgImage else { return nil }
        let pixelWidth = CGFloat(cg.width)
        let pixelHeight = CGFloat(cg.height)
        let cropWidth = min(pixelWidth, max(1, pixelWidth * widthRatio))
        let cropHeight = min(pixelHeight, max(1, cropWidth / max(aspect, 0.2)))
        let center = position.normalizedCenter
        var originX = center.x * pixelWidth - cropWidth / 2
        var originY = center.y * pixelHeight - cropHeight / 2
        originX = min(max(0, originX), pixelWidth - cropWidth)
        originY = min(max(0, originY), pixelHeight - cropHeight)
        let rect = CGRect(x: originX.rounded(), y: originY.rounded(),
                          width: cropWidth.rounded(), height: cropHeight.rounded())
        guard let cropped = cg.cropping(to: rect) else { return nil }
        return UIImage(cgImage: cropped)
    }
}