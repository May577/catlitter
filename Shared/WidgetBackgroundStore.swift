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

/// App Group 里的背景清单：当前版本的文件名、裁剪框、更新时间与版本号。
public struct WidgetBackgroundManifest: Codable, Equatable {
    public var lightFileName: String?
    public var darkFileName: String?
    public var rect: WidgetCropRect
    public var updatedAt: Date
    public var version: Int

    public init(lightFileName: String? = nil,
                darkFileName: String? = nil,
                rect: WidgetCropRect = .standard,
                updatedAt: Date = Date(timeIntervalSince1970: 0),
                version: Int = 0) {
        self.lightFileName = lightFileName
        self.darkFileName = darkFileName
        self.rect = rect
        self.updatedAt = updatedAt
        self.version = version
    }

    public static let standard = WidgetBackgroundManifest()

    public func fileName(dark: Bool) -> String? {
        let preferred = dark ? darkFileName : lightFileName
        return preferred ?? (dark ? lightFileName : darkFileName)
    }

    public var hasAnyImage: Bool {
        lightFileName != nil || darkFileName != nil
    }
}

public struct WidgetCropResult {
    public let image: UIImage
    /// 实际裁剪区域（截图像素坐标）。
    public let rect: CGRect
    public let imageSize: CGSize
    public let fileName: String
    public let source: WidgetCropRect
    public let version: Int

    public var debugText: String {
        "\(fileName) v\(version) · x\(Int(rect.origin.x)) y\(Int(rect.origin.y)) " +
        "w\(Int(rect.width)) h\(Int(rect.height)) · " + source.debugText
    }
}

/// 小组件透明背景。图片文件名带版本号，读取永远直接落盘，避开进程缓存与系统图片缓存。
public final class WidgetBackgroundStore {
    public static let shared = WidgetBackgroundStore()

    public static let manifestFileName = "widget_state.json"
    public static let legacyCropFileName = "widget_crop.json"
    public static let legacyLightFileName = "widget_bg_light.jpg"
    public static let legacyDarkFileName = "widget_bg_dark.jpg"

    private init() {}

    public static var container: URL {
        if let shared = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: LitterStore.appGroup) {
            return shared
        }
        return URL(fileURLWithPath: NSTemporaryDirectory())
    }

    public static var manifestURL: URL {
        container.appendingPathComponent(manifestFileName)
    }

    public static func url(forFile name: String) -> URL {
        container.appendingPathComponent(name)
    }

    // MARK: - 清单

    public var manifest: WidgetBackgroundManifest {
        get {
            if let data = try? Data(contentsOf: Self.manifestURL),
               let value = try? JSONDecoder().decode(WidgetBackgroundManifest.self, from: data) {
                return value
            }
            return migratedManifest()
        }
        set {
            write(newValue, bumpVersion: false)
        }
    }

    private func migratedManifest() -> WidgetBackgroundManifest {
        var value = WidgetBackgroundManifest.standard
        if let data = try? Data(contentsOf: Self.container.appendingPathComponent(Self.legacyCropFileName)),
           let params = try? JSONDecoder().decode(LegacyCropParams.self, from: data) {
            value.rect = params.rect
        }
        if FileManager.default.fileExists(atPath: Self.url(forFile: Self.legacyLightFileName).path) {
            value.lightFileName = Self.legacyLightFileName
        }
        if FileManager.default.fileExists(atPath: Self.url(forFile: Self.legacyDarkFileName).path) {
            value.darkFileName = Self.legacyDarkFileName
        }
        return value
    }

    private struct LegacyCropParams: Codable {
        var rect: WidgetCropRect
    }

    private func write(_ value: WidgetBackgroundManifest, bumpVersion: Bool) {
        var stored = value
        if bumpVersion {
            stored.version = manifest.version + 1
            stored.updatedAt = Date()
        }
        if let data = try? JSONEncoder().encode(stored) {
            try? data.write(to: Self.manifestURL, options: .atomic)
        }
    }

    // MARK: - 参数

    public var rect: WidgetCropRect {
        get { manifest.rect }
        set {
            var value = manifest
            value.rect = newValue
            write(value, bumpVersion: true)
            WidgetRefresh.poke()
        }
    }

    public var version: Int { manifest.version }

    // MARK: - 图片

    public func hasImage(dark: Bool) -> Bool {
        guard let name = manifest.fileName(dark: dark) else { return false }
        return FileManager.default.fileExists(atPath: Self.url(forFile: name).path)
    }

    public var lightFileName: String? { manifest.lightFileName }

    public var darkFileName: String? { manifest.darkFileName }

    /// 保存为新版本文件，旧文件随后清掉。
    @discardableResult
    public func save(_ image: UIImage, dark: Bool) -> Bool {
        guard let data = image.jpegData(compressionQuality: 0.92) else { return false }
        let stamp = Int(Date().timeIntervalSince1970)
        let name = "widget_bg_\(dark ? "dark" : "light")_v\(stamp).jpg"
        do {
            try data.write(to: Self.url(forFile: name), options: .atomic)
        } catch {
            return false
        }

        var value = manifest
        let obsolete = dark ? value.darkFileName : value.lightFileName
        if dark {
            value.darkFileName = name
        } else {
            value.lightFileName = name
        }
        write(value, bumpVersion: true)

        if let obsolete, obsolete != name {
            try? FileManager.default.removeItem(at: Self.url(forFile: obsolete))
        }
        WidgetRefresh.poke()
        return true
    }

    /// 每次都从磁盘重新读，不吃任何缓存。
    public func load(dark: Bool) -> (image: UIImage, fileName: String)? {
        guard let name = manifest.fileName(dark: dark) else { return nil }
        guard let data = try? Data(contentsOf: Self.url(forFile: name)),
              let image = UIImage(data: data) else { return nil }
        return (image, name)
    }

    public func clear(dark: Bool) {
        var value = manifest
        let target = dark ? value.darkFileName : value.lightFileName
        if dark {
            value.darkFileName = nil
        } else {
            value.lightFileName = nil
        }
        write(value, bumpVersion: true)
        if let target {
            try? FileManager.default.removeItem(at: Self.url(forFile: target))
        }
        WidgetRefresh.poke()
    }

    // MARK: - 裁剪

    /// 直接用保存的归一化框裁剪，App 预览与桌面组件同一条路径。
    public func crop(dark: Bool, aspect: CGFloat) -> WidgetCropResult? {
        let manifest = self.manifest
        guard let loaded = load(dark: dark),
              let cg = loaded.image.cgImage else { return nil }

        let pixelWidth = CGFloat(cg.width)
        let pixelHeight = CGFloat(cg.height)
        let safeAspect = max(aspect, 0.2)
        let box = manifest.rect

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
                                fileName: loaded.fileName,
                                source: box,
                                version: manifest.version)
    }
}
