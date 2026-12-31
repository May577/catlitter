import Foundation

/// 组件位置预设。
///
/// 坐标按 iPhone 13 Pro Max 校准：截图 1284×2778 px、逻辑 428×926 pt、3x、标准缩放、视角缩放关闭。
/// 小号 170×170pt、中号 364×170pt，左右边距 27pt、两列间隙 34pt、行间隙 34pt。
/// 归一化值全部由 pt 直接除以屏幕尺寸得到，不再靠目测。
enum WidgetGrid {
    static let screenWidth: CGFloat = 428
    static let screenHeight: CGFloat = 926
    static let smallSize: CGFloat = 170
    static let mediumWidth: CGFloat = 364
    static let sideMargin: CGFloat = 27
    static let columnGap: CGFloat = 34
    static let rowGap: CGFloat = 34

    /// 小号宽、高归一化。
    static let smallW = Double(smallSize / screenWidth)            // 0.397
    static let smallH = Double(smallSize / screenHeight)           // 0.184
    /// 中号宽归一化。
    static let mediumW = Double(mediumWidth / screenWidth)         // 0.850
    /// 左列起点。
    static let leftX = Double(sideMargin / screenWidth)            // 0.063
    /// 右列起点 = 27 + 170 + 34。
    static let rightX = Double((sideMargin + smallSize + columnGap) / screenWidth)  // 0.540
    /// 首行起点。
    static let firstY: Double = 0.085                              // 78~80pt，取 0.085
    /// 行步长 = 组件高 + 行间隙 = 204pt。
    static let rowStep = Double((smallSize + rowGap) / screenHeight)  // 0.220

    static func rowY(_ index: Int) -> Double {
        firstY + rowStep * Double(index)
    }
}

struct WidgetPreset: Identifiable, Equatable {
    let id: String
    let title: String
    let size: WidgetSize
    let rect: WidgetCropRect
}

enum WidgetPresets {
    static let small: [WidgetPreset] = [
        WidgetPreset(id: "s_tl", title: "左上",
                     size: .small,
                     rect: WidgetCropRect(x: WidgetGrid.leftX, y: WidgetGrid.rowY(0),
                                          w: WidgetGrid.smallW, h: WidgetGrid.smallH)),
        WidgetPreset(id: "s_tr", title: "右上",
                     size: .small,
                     rect: WidgetCropRect(x: WidgetGrid.rightX, y: WidgetGrid.rowY(0),
                                          w: WidgetGrid.smallW, h: WidgetGrid.smallH)),
        WidgetPreset(id: "s_ml", title: "左中",
                     size: .small,
                     rect: WidgetCropRect(x: WidgetGrid.leftX, y: WidgetGrid.rowY(1),
                                          w: WidgetGrid.smallW, h: WidgetGrid.smallH)),
        WidgetPreset(id: "s_mr", title: "右中",
                     size: .small,
                     rect: WidgetCropRect(x: WidgetGrid.rightX, y: WidgetGrid.rowY(1),
                                          w: WidgetGrid.smallW, h: WidgetGrid.smallH)),
        WidgetPreset(id: "s_bl", title: "左下",
                     size: .small,
                     rect: WidgetCropRect(x: WidgetGrid.leftX, y: WidgetGrid.rowY(2),
                                          w: WidgetGrid.smallW, h: WidgetGrid.smallH)),
        WidgetPreset(id: "s_br", title: "右下",
                     size: .small,
                     rect: WidgetCropRect(x: WidgetGrid.rightX, y: WidgetGrid.rowY(2),
                                          w: WidgetGrid.smallW, h: WidgetGrid.smallH))
    ]

    static let medium: [WidgetPreset] = [
        WidgetPreset(id: "m_top", title: "顶部",
                     size: .medium,
                     rect: WidgetCropRect(x: WidgetGrid.leftX, y: WidgetGrid.rowY(0),
                                          w: WidgetGrid.mediumW, h: WidgetGrid.smallH)),
        WidgetPreset(id: "m_mid", title: "中间",
                     size: .medium,
                     rect: WidgetCropRect(x: WidgetGrid.leftX, y: WidgetGrid.rowY(1),
                                          w: WidgetGrid.mediumW, h: WidgetGrid.smallH)),
        WidgetPreset(id: "m_bottom", title: "底部",
                     size: .medium,
                     rect: WidgetCropRect(x: WidgetGrid.leftX, y: WidgetGrid.rowY(2),
                                          w: WidgetGrid.mediumW, h: WidgetGrid.smallH))
    ]

    static let all: [WidgetPreset] = small + medium
}
