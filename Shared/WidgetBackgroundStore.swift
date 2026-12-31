import Foundation
import UIKit

/// 归一化裁剪框，坐标相对整张截图的宽高（0...1）。
public struct WidgetCropRect: Codable, Equatable {
    public var x: Double
    public var y: Double
    public var w: Double
    public var h: Double

    public init(x: Double = 0.06, y: Double = 0.06, w: Double = 0.42, h: Double = 0.18) {
        self.x = x
        self.y = y
        self.w = w
        self.h = h
    }

    public static let standard = WidgetCropRect()

    public var debugText: String {
        String(format: "x %.3f  y %.3f  w %.3f  h %.3f", x, y, w, h)
    }
}

public struct WidgetCropParams: Codable, Equatable {
    public var rect: WidgetCropRect

    public init(rect: WidgetCropRect = .standard) {
        self.rect = rect
    }

    public static let standard = WidgetCropParams()
}

public struct WidgetCropResult {
    public let image: UIImage
    /// 实际裁剪区域（截图像素坐标）。
    public let rect: CGRect
    public let imageSize: CGSize
    public let fileName: String
    public let source: WidgetCropRect

    public var debugText: String {
        "\(fileName) · x\(Int(rect.origin.x)) y\(Int(rect.origin.y)) " +
        "w\(Int(rect.width)) h\(Int(rect.height)) · " + source.debugText
    }
}

/// 小组件透明背景：截图存 App Group，App 与 widget 用同一个函数按归一化框裁剪。
public final class WidgetBackgroundStore {
    public static let shared = WidgetBackgroundStore()

    public static let lightFileName = "widget_bg_light.jpg"
    public static let darkFileName = "widget_bg_dark.jpg"
    public static let paramsFileName = "widget_crop.json"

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
            return .standard
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                try? data.write(to: Self.paramsURL, options: .atomic)
            }
            WidgetRefresh.poke()
        }
    }

    public var rect: WidgetCropRect {
        get { params.rect }
        set { params = WidgetCropParams(rect: newValue) }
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

    // MARK: - 裁剪

    /// 按归一化框裁出与组件宽高比一致的画面。App 预览与桌面组件走同一条路径。
    public func crop(dark: Bool,
                     aspect: CGFloat,
                     params override: WidgetCropParams? = nil) -> WidgetCropResult? {
        let value = override ?? params
        guard let image = load(dark: dark), let cg = image.cgImage else { return nil }

        let pixelWidth = CGFloat(cg.width)
        let pixelHeight = CGFloat(cg.height)
        let safeAspect = max(aspect, 0.2)
        let box = value.rect

        var width = CGFloat(min(max(box.w, 0.02), 1.0)) * pixelWidth
        var height = width / safeAspect
        let maxHeight = CGFloat(min(max(box.h, 0.02), 1.0)) * pixelHeight
        if height > maxHeight {
            height = maxHeight
            width = height * safeAspect
        }

        let centerX = (CGFloat(box.x) + CGFloat(box.w) / 2) * pixelWidth
        let centerY = (CGFloat(box.y) + CGFloat(box.h) / 2) * pixelHeight

        var originX = centerX - width / 2
        var originY = centerY - height / 2
        originX = min(max(0, originX), max(0, pixelWidth - width))
        originY = min(max(0, originY), max(0, pixelHeight - height))

        let rect = CGRect(x: originX.rounded(), y: originY.rounded(),
                          width: max(1, width.rounded()), height: max(1, height.rounded()))
        guard let cropped = cg.cropping(to: rect) else { return nil }
        return WidgetCropResult(image: UIImage(cgImage: cropped),
                                rect: rect,
                                imageSize: CGSize(width: pixelWidth, height: pixelHeight),
                                fileName: dark ? Self.darkFileName : Self.lightFileName,
                                source: box)
    }
}
