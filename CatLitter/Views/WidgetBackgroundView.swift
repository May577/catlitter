import SwiftUI
import UIKit

struct WidgetBackgroundView: View {
    @EnvironmentObject private var store: LitterStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.presentationMode) private var presentationMode

    @State private var rect: WidgetCropRect = WidgetBackgroundStore.shared.rect
    @State private var pickingDark = false
    @State private var showPicker = false
    @State private var editingDark = true
    @State private var familyIndex = 0
    @State private var previewDark = true
    @State private var revision = 0

    private var familyAspect: CGFloat { familyIndex == 0 ? 1.0 : 364.0 / 170.0 }

    private var editingImage: UIImage? {
        WidgetBackgroundStore.shared.load(dark: editingDark)?.image
    }

    private var previewCrop: WidgetCropResult? {
        WidgetBackgroundStore.shared.crop(dark: previewDark, aspect: familyAspect)
    }

    private var manifest: WidgetBackgroundManifest {
        WidgetBackgroundStore.shared.manifest
    }

    private var manifestSummary: String {
        let light = manifest.lightFileName ?? "无"
        let dark = manifest.darkFileName ?? "无"
        return "版本 v\(manifest.version) · 浅色 \(light) · 深色 \(dark)"
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.05, green: 0.09, blue: 0.13).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        hintCard
                        pickerCard
                        presetCard
                        cropEditorCard
                        previewCard
                        saveRow
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 12)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("小组件透明背景")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { presentationMode.wrappedValue.dismiss() }
                }
            }
            .sheet(isPresented: $showPicker) {
                ScreenshotPicker { image in
                    let saved = WidgetBackgroundStore.shared.save(image, dark: pickingDark)
                    if saved {
                        editingDark = pickingDark
                        revision += 1
                        toast.show(pickingDark ? "深色截图已保存" : "浅色截图已保存")
                    } else {
                        toast.show("保存失败", symbol: "exclamationmark.triangle.fill")
                    }
                    showPicker = false
                } onCancel: {
                    showPicker = false
                }
            }
        }
        .navigationViewStyle(.stack)
        .toastOverlay()
        .onAppear {
            rect = WidgetBackgroundStore.shared.rect
        }
    }

    private var hintCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.circle.fill").foregroundColor(.orange)
                Text("截屏前先关掉视角缩放")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
            }
            Text("设置 > 墙纸 > 关闭「视角缩放」。截图里不要包含这个小组件本身 —— 先删掉它，或者翻到一个空白主屏页再截。")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.58))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 20, tint: .orange.opacity(0.14), padding: 14)
    }

    private var pickerCard: some View {
        VStack(spacing: 12) {
            shotRow(title: "浅色截图", dark: false, hasImage: WidgetBackgroundStore.shared.hasImage(dark: false))
            Divider().background(Color.white.opacity(0.08))
            shotRow(title: "深色截图", dark: true, hasImage: WidgetBackgroundStore.shared.hasImage(dark: true))
        }
        .liquidGlass(cornerRadius: 20, tint: .cyan.opacity(0.1), padding: 14)
    }

    private func shotRow(title: String, dark: Bool, hasImage: Bool) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(dark ? Color.black.opacity(0.5) : Color.white.opacity(0.85))
                    .frame(width: 44, height: 44)
                if let loaded = WidgetBackgroundStore.shared.load(dark: dark) {
                    Image(uiImage: loaded.image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                } else {
                    Image(systemName: "photo")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(dark ? .white.opacity(0.5) : .black.opacity(0.4))
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                Text(hasImage ? (editingDark == dark ? "已设置 · 正在编辑" : "已设置") : "未设置")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.45))
            }

            Spacer()

            Button(hasImage ? "更换" : "选择") {
                pickingDark = dark
                showPicker = true
            }
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundColor(.cyan)

            if hasImage {
                Button {
                    WidgetBackgroundStore.shared.clear(dark: dark)
                    revision += 1
                    toast.show("已清除", symbol: "trash.fill")
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.white.opacity(0.35))
                }
                .buttonStyle(.plain)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if hasImage { editingDark = dark }
        }
    }

    private var presetCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("位置预设")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
                Text("iPhone 13 Pro Max 网格")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.35))
            }

            presetGroup(title: "小号 170×170", presets: WidgetPresets.small)
            presetGroup(title: "中号 364×170", presets: WidgetPresets.medium)

            Text("截图按 1284×2778（3x）、标准缩放、关闭视角缩放校准。点一个预设即可直接套用，不用手拖。")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.35))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 20, tint: .purple.opacity(0.12), padding: 14)
    }

    private func presetGroup(title: String, presets: [WidgetPreset]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.45))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(presets) { preset in
                    Button {
                        apply(preset)
                    } label: {
                        Text(preset.title)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(isActive(preset) ? .black : .white.opacity(0.78))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(isActive(preset) ? Color.cyan : Color.white.opacity(0.07))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func isActive(_ preset: WidgetPreset) -> Bool {
        let target = preset.rect
        let current = rect
        let close = abs(target.x - current.x) < 0.004
            && abs(target.y - current.y) < 0.004
            && abs(target.w - current.w) < 0.004
            && abs(target.h - current.h) < 0.004
        let sizeMatches = (preset.size == .small && familyIndex == 0)
            || (preset.size == .medium && familyIndex == 1)
        return close && sizeMatches
    }

    private func apply(_ preset: WidgetPreset) {
        rect = preset.rect
        familyIndex = preset.size == .small ? 0 : 1
        WidgetBackgroundStore.shared.rect = preset.rect
        revision += 1
        toast.show("已套用 \(preset.title) \(preset.size == .small ? "小号" : "中号")", symbol: "checkmark.circle.fill")
    }

    private var cropEditorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("拖动框对齐组件位置")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
                Picker("图", selection: $editingDark) {
                    Text("浅").tag(false)
                    Text("深").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 96)
            }

            ScreenshotCropEditor(image: editingImage,
                                 imageRevision: revision,
                                 rect: $rect) {
                commitRect()
            }
            .frame(height: 360)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            )

            sliderRow(title: "框宽", value: Binding(
                get: { rect.w },
                set: { rect.w = min(max(0.05, $0), 1 - rect.x) }
            ), range: 0.05...1.0)

            sliderRow(title: "框高", value: Binding(
                get: { rect.h },
                set: { rect.h = min(max(0.02, $0), 1 - rect.y) }
            ), range: 0.02...1.0)

            Text(rect.debugText)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.42))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 20, tint: .purple.opacity(0.12), padding: 14)
    }

    private func commitRect() {
        WidgetBackgroundStore.shared.rect = rect
        revision += 1
    }

    private func sliderRow(title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.55))
                Spacer()
                Text(String(format: "%.3f", value.wrappedValue))
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.7))
            }
            Slider(value: value, in: range) { editing in
                if !editing {
                    WidgetBackgroundStore.shared.rect = rect
                }
            }
            .accentColor(.cyan)
            .onChange(of: value.wrappedValue) { _ in
                WidgetBackgroundStore.shared.rect = rect
            }
        }
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("预览")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
                Picker("尺寸", selection: $familyIndex) {
                    Text("小").tag(0)
                    Text("中").tag(1)
                }
                .pickerStyle(.segmented)
                .frame(width: 100)
            }

            HStack {
                Spacer()
                previewTile
                Spacer()
            }

            HStack {
                Spacer()
                Picker("模式", selection: $previewDark) {
                    Text("浅色").tag(false)
                    Text("深色").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 140)
                Spacer()
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(previewCrop?.debugText ?? "未设置截图，回退深色渐变")
                Text(manifestSummary)
                Text("桌面按系统明暗选图：深色壁纸读深色文件，浅色壁纸读浅色文件。只设了一张时两种模式共用这一张。")
                    .foregroundColor(.white.opacity(0.32))
            }
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .foregroundColor(.white.opacity(0.42))
            .fixedSize(horizontal: false, vertical: true)

            Text("桌面组件与这里用同一条裁剪路径、同一张图、同一组归一化参数。")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 20, tint: .mint.opacity(0.1), padding: 14)
    }

    private var previewNextDate: Date? {
        guard let last = store.lastDate else { return nil }
        return last.addingTimeInterval(Double(store.intervalDays) * 86400)
    }

    private var previewCountdown: LitterCountdown? {
        previewNextDate.map { LitterFormat.countdown($0.timeIntervalSinceNow) }
    }

    /// 与桌面组件完全同一个视图，只套一个模拟尺寸的圆角框。
    private var previewTile: some View {
        let width: CGFloat = familyIndex == 0 ? 155 : 329
        let height: CGFloat = width / familyAspect

        return WidgetCardView(countdown: previewCountdown,
                              size: familyIndex == 0 ? .small : .medium,
                              colorScheme: previewDark ? .dark : .light)
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.35), radius: 14, y: 8)
    }

    private var saveRow: some View {
        Button {
            WidgetBackgroundStore.shared.rect = rect
            revision += 1
            toast.show("已保存 v\(WidgetBackgroundStore.shared.manifest.version) 并刷新组件", symbol: "checkmark.circle.fill")
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.down")
                Text("保存裁剪框并刷新小组件")
            }
        }
        .buttonStyle(LiquidGlassButtonStyle(prominent: true))
    }
}

/// 在整张截图上叠一个可拖动、可缩放的框，保存归一化坐标。
struct ScreenshotCropEditor: View {
    let image: UIImage?
    let imageRevision: Int
    @Binding var rect: WidgetCropRect
    let onCommit: () -> Void

    @State private var dragStart: WidgetCropRect?
    @State private var resizeStart: WidgetCropRect?

    var body: some View {
        GeometryReader { geo in
            let fit = fittedRect(in: geo.size)
            ZStack(alignment: .topLeading) {
                Color.black.opacity(0.35)

                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: geo.size.width, height: geo.size.height)
                } else {
                    VStack(spacing: 6) {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 22, weight: .light))
                            .foregroundColor(.white.opacity(0.35))
                        Text("先选一张主屏截图")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.4))
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }

                if image != nil {
                    cropBox(fit: fit)
                }
            }
            .id(imageRevision)
        }
    }

    private func fittedRect(in container: CGSize) -> CGRect {
        guard let image, image.size.width > 0, image.size.height > 0 else {
            return CGRect(origin: .zero, size: container)
        }
        let imageAspect = image.size.width / image.size.height
        let containerAspect = container.width / max(container.height, 1)
        if imageAspect > containerAspect {
            let w = container.width
            let h = w / imageAspect
            return CGRect(x: 0, y: (container.height - h) / 2, width: w, height: h)
        }
        let h = container.height
        let w = h * imageAspect
        return CGRect(x: (container.width - w) / 2, y: 0, width: w, height: h)
    }

    private func cropBox(fit: CGRect) -> some View {
        let originX = fit.minX + CGFloat(rect.x) * fit.width
        let originY = fit.minY + CGFloat(rect.y) * fit.height
        let width = max(28, CGFloat(rect.w) * fit.width)
        let height = max(20, CGFloat(rect.h) * fit.height)

        return ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color.cyan.opacity(0.16))
                .overlay(Rectangle().strokeBorder(Color.cyan, lineWidth: 1.5))
                .frame(width: width, height: height)
                .offset(x: originX, y: originY)
                .gesture(dragGesture(fit: fit))

            Circle()
                .fill(Color.cyan)
                .frame(width: 22, height: 22)
                .overlay(
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.black)
                )
                .offset(x: originX + width - 11, y: originY + height - 11)
                .gesture(resizeGesture(fit: fit))
        }
    }

    private func dragGesture(fit: CGRect) -> some Gesture {
        DragGesture()
            .onChanged { value in
                if dragStart == nil { dragStart = rect }
                guard let base = dragStart, fit.width > 0, fit.height > 0 else { return }
                let dx = Double(value.translation.width / fit.width)
                let dy = Double(value.translation.height / fit.height)
                var next = base
                next.x = min(max(0, base.x + dx), max(0, 1 - base.w))
                next.y = min(max(0, base.y + dy), max(0, 1 - base.h))
                rect = next
            }
            .onEnded { _ in
                dragStart = nil
                onCommit()
            }
    }

    private func resizeGesture(fit: CGRect) -> some Gesture {
        DragGesture()
            .onChanged { value in
                if resizeStart == nil { resizeStart = rect }
                guard let base = resizeStart, fit.width > 0, fit.height > 0 else { return }
                let dw = Double(value.translation.width / fit.width)
                let dh = Double(value.translation.height / fit.height)
                var next = base
                next.w = min(max(0.06, base.w + dw), max(0.06, 1 - base.x))
                next.h = min(max(0.03, base.h + dh), max(0.03, 1 - base.y))
                rect = next
            }
            .onEnded { _ in
                resizeStart = nil
                onCommit()
            }
    }
}

struct ScreenshotPicker: UIViewControllerRepresentable {
    let onPicked: (UIImage) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.mediaTypes = ["public.image"]
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onPicked: onPicked, onCancel: onCancel)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onPicked: (UIImage) -> Void
        let onCancel: () -> Void

        init(onPicked: @escaping (UIImage) -> Void, onCancel: @escaping () -> Void) {
            self.onPicked = onPicked
            self.onCancel = onCancel
        }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                onPicked(image)
            } else {
                onCancel()
            }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCancel()
        }
    }
}
