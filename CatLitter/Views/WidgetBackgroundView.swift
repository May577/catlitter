import SwiftUI
import UIKit

struct WidgetBackgroundView: View {
    @EnvironmentObject private var store: LitterStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.presentationMode) private var presentationMode

    @State private var params: WidgetCropParams = WidgetBackgroundStore.shared.params
    @State private var pickingDark = false
    @State private var showPicker = false
    @State private var familyIndex = 0
    @State private var previewDark = true
    @State private var revision = 0

    private var familyAspect: CGFloat { familyIndex == 0 ? 1.0 : 2.06 }
    private var familyWidthRatio: CGFloat { familyIndex == 0 ? 0.42 : 0.90 }

    private var previewCrop: WidgetCropResult? {
        WidgetBackgroundStore.shared.crop(
            dark: previewDark,
            aspect: familyAspect,
            widthRatio: familyWidthRatio,
            params: params
        )
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.05, green: 0.09, blue: 0.13).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        hintCard
                        pickerCard
                        positionCard
                        adjustCard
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
                        revision += 1
                        toast.show(pickingDark ? "深色背景已保存" : "浅色背景已保存")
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
            params = WidgetBackgroundStore.shared.params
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
            Text("设置 > 墙纸 > 关闭「视角缩放」。最好翻到一个还没放这个组件、也没图标的空白主屏页再截，这样裁出来的区域干净，不会把旧组件或图标截进去。")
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
                if let image = WidgetBackgroundStore.shared.load(dark: dark) {
                    Image(uiImage: image)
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
                Text(hasImage ? "已设置" : "未设置")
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
    }

    private var positionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("快速位置")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.7))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(WidgetBackgroundPosition.allCases) { item in
                    Button {
                        params.position = item
                        withAnimation(Easing.quick) { revision += 1 }
                    } label: {
                        Text(item.title)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(params.position == item ? .black : .white.opacity(0.75))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(params.position == item ? Color.cyan : Color.white.opacity(0.07))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 20, tint: .purple.opacity(0.12), padding: 14)
    }

    private var adjustCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("微调")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
                Button("复位") {
                    params = WidgetCropParams(position: params.position)
                    withAnimation(Easing.quick) { revision += 1 }
                }
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(.cyan)
            }

            sliderRow(title: "左右偏移", value: $params.offsetX, range: -0.5...0.5)
            sliderRow(title: "上下偏移", value: $params.offsetY, range: -0.5...0.5)
            sliderRow(title: "缩放", value: $params.zoom, range: 0.5...2.5)

            if let rect = previewCrop?.rect {
                Text("裁剪区域 x\(Int(rect.origin.x)) y\(Int(rect.origin.y)) w\(Int(rect.width)) h\(Int(rect.height))")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.42))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 20, tint: .cyan.opacity(0.1), padding: 14)
    }

    private func sliderRow(title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.55))
                Spacer()
                Text(String(format: "%.2f", value.wrappedValue))
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.7))
            }
            Slider(value: value, in: range) { editing in
                if !editing { revision += 1 }
            }
            .accentColor(.cyan)
            .onChange(of: value.wrappedValue) { _ in
                revision += 1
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

            Text(previewCrop?.debugText ?? "未设置截图，使用默认深色渐变")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.42))
                .fixedSize(horizontal: false, vertical: true)

            Text("桌面与这里用的是同一个裁剪函数、同一张截图、同一组参数，看到什么样装上去就是什么样。")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 20, tint: .mint.opacity(0.1), padding: 14)
    }

    private var previewTile: some View {
        let height: CGFloat = familyIndex == 0 ? 150 : 150 / 1.03

        return ZStack(alignment: .topLeading) {
            if let image = previewCrop?.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: familyIndex == 0 ? 150 : 300, height: height)
                    .clipped()
                Color.black.opacity(0.30)
            } else {
                LinearGradient(
                    colors: [Color(red: 0.06, green: 0.12, blue: 0.17), Color(red: 0.02, green: 0.05, blue: 0.09)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text("💩").font(.system(size: 10))
                    Text("踩屎大王")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.75))
                }
                Text(previewElapsed)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .minimumScaleFactor(0.6)
                    .lineLimit(2)
                Text("今日 \(store.statistics.today) · 30 天 \(store.statistics.last30Days)")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
            }
            .padding(12)
        }
        .frame(width: familyIndex == 0 ? 150 : 300, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 14, y: 8)
        .id(revision)
    }

    private var previewElapsed: String {
        guard let last = store.lastDate else { return "还没有记录" }
        let remaining = last.addingTimeInterval(Double(store.intervalDays) * 86400).timeIntervalSinceNow
        return LitterFormat.countdown(remaining).headline
    }

    private var saveRow: some View {
        Button {
            WidgetBackgroundStore.shared.params = params
            toast.show("已保存并刷新组件", symbol: "checkmark.circle.fill")
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.down")
                Text("保存参数并刷新小组件")
            }
        }
        .buttonStyle(LiquidGlassButtonStyle(prominent: true))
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
