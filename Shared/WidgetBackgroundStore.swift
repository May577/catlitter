import Foundation
import UIKit

/// 小组件背景位置。归一化中心点，用于从整屏截图里裁出与桌面组件对应的区域。
public enum WidgetBackgroundPosition: String, CaseIterable, Identifiable, Codable {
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

/// 裁剪参数。App 预览与桌面组件读的是同一份，保证画面一致。
public struct WidgetCropParams: Codable, Equatable {
    public var position: WidgetBackgroundPosition
    /// 归一化水平微调，-0.5...0.5。
    public var offsetX: Double
    /// 归一化垂直微调，-0.5...0.5。
    public var offsetY: Double
    /// 缩放，>1 裁得更小（画面更大）。
    public var zoom: Double

    public init(position: WidgetBackgroundPosition = .topLeft,
                offsetX: Double = 0,
                offsetY: Double = 0,
                zoom: Double = 1) {
        self.position = position
        self.offsetX = offsetX
        self.offsetY = offsetY
        self.zoom = zoom
    }

    public static let standard = WidgetCropParams()
}

public struct WidgetCropResult {
    public let image: UIImage
    /// 实际裁剪区域（截图像素坐标）。
    public let rect: CGRect
    public let imageSize: CGSize
    public let fileName: String
    public let params: WidgetCropParams

    public var debugText: String {
        "\(fileName) · \(params.position.title) · x\(Int(rect.origin.x)) y\(Int(rect.origin.y)) " +
        "w\(Int(rect.width)) h\(Int(rect.height)) · zoom \(String(format: "%.2f", params.zoom))"
    }
}

/// 小组件透明背景：把截图存进 App Group，widget 侧按参数裁剪。
public final class WidgetBackgroundStore {
    public static let shared = WidgetBackgroundStore()

    public static let lightFileName = "widget_bg_light.jpg"
    public static let darkFileName = "widget_bg_dark.jpg"
    public static let paramsFileName = "widget_crop.json"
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

    private static var paramsURL: URL {
        container.appendingPathComponent(paramsFileName)
    }

    // MARK: - 参数

    public var params: WidgetCropParams {
        get {
            if let data = try? Data(contentsOf: Self.paramsURL),
               let value = try? JSONDecoder().decode(WidgetCropParams.self, from: data) {
                return value
            }
            return WidgetCropParams.standard
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                try? data.write(to: Self.paramsURL, options: .atomic)
            }
            WidgetRefresh.poke()
        }
    }

    /// 兼容旧调用。
    public var position: WidgetBackgroundPosition {
        get { params.position }
        set {
            var value = params
            value.position = newValue
            params = value
        }
    }

    // MARK: - 图片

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

    // MARK: - 裁剪（App 与 widget 共用同一个函数）

    public func crop(dark: Bool,
                     aspect: CGFloat,
                     widthRatio: CGFloat,
                     params override: WidgetCropParams? = nil) -> WidgetCropResult? {
        let value = override ?? params
        guard let image = load(dark: dark), let cg = image.cgImage else { return nil }

        let pixelWidth = CGFloat(cg.width)
        let pixelHeight = CGFloat(cg.height)
        let zoom = min(max(CGFloat(value.zoom), 0.5), 3.0)
        let safeAspect = max(aspect, 0.2)

        var cropWidth = min(pixelWidth, max(1, pixelWidth * widthRatio / zoom))
        var cropHeight = min(pixelHeight, max(1, cropWidth / safeAspect))
        if cropHeight > pixelHeight {
            cropHeight = pixelHeight
            cropWidth = min(pixelWidth, cropHeight * safeAspect)
        }

        let centerX = (value.position.normalizedCenter.x + CGFloat(value.offsetX)) * pixelWidth
        let centerY = (value.position.normalizedCenter.y + CGFloat(value.offsetY)) * pixelHeight

        var originX = centerX - cropWidth / 2
        var originY = centerY - cropHeight / 2
        originX = min(max(0, originX), pixelWidth - cropWidth)
        originY = min(max(0, originY), pixelHeight - cropHeight)

        let rect = CGRect(x: originX.rounded(), y: originY.rounded(),
                          width: cropWidth.rounded(), height: cropHeight.rounded())
        guard let cropped = cg.cropping(to: rect) else { return nil }
        return WidgetCropResult(image: UIImage(cgImage: cropped),
                                rect: rect,
                                imageSize: CGSize(width: pixelWidth, height: pixelHeight),
                                fileName: dark ? Self.darkFileName : Self.lightFileName,
                                params: value)
    }

    /// 兼容旧调用。
    public func cropped(dark: Bool,
                        aspect: CGFloat,
                        widthRatio: CGFloat,
                        position: WidgetBackgroundPosition) -> UIImage? {
        var value = params
        value.position = position
        return crop(dark: dark, aspect: aspect, widthRatio: widthRatio, params: value)?.image
    }
}

public extension WidgetCropParams {
    var debugSummary: String {
        "\(position.title) x\(String(format: "%.2f", offsetX)) y\(String(format: "%.2f", offsetY)) z\(String(format: "%.2f", zoom))"
    }
}
