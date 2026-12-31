import SwiftUI
import UIKit

struct WidgetBackgroundView: View {
    @EnvironmentObject private var store: LitterStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.presentationMode) private var presentationMode

    @State private var position: WidgetBackgroundPosition = WidgetBackgroundStore.shared.position
    @State private var pickingDark = false
    @State private var showPicker = false
    @State private var familyIndex = 0
    @State private var previewDark = true
    @State private var revision = 0

    private var familyAspect: CGFloat { familyIndex == 0 ? 1.0 : 2.06 }
    private var familyWidthRatio: CGFloat { familyIndex == 0 ? 0.42 : 0.90 }

    var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.05, green: 0.09, blue: 0.13).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        hintCard
                        pickerCard
                        positionCard
                        previewCard
                        footerCard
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
            position = WidgetBackgroundStore.shared.position
        }
    }

    private var hintCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.circle.fill").foregroundColor(.orange)
                Text("截屏前先关闭视角缩放")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
            }
            Text("设置 > 墙纸 > 关闭「视角缩放」，然后在主屏幕截一张完整截图。组件会按你选的位置从截图里裁出对应区域。")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.55))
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
            Text("组件位置")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.7))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(WidgetBackgroundPosition.allCases) { item in
                    Button {
                        position = item
                        WidgetBackgroundStore.shared.position = item
                        revision += 1
                    } label: {
                        Text(item.title)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(position == item ? .black : .white.opacity(0.75))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(position == item ? Color.cyan : Color.white.opacity(0.07))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 20, tint: .purple.opacity(0.12), padding: 14)
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("裁剪预览")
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

            Text("对应桌面上的实际区域，切换浅色/深色看各自效果。")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 20, tint: .mint.opacity(0.1), padding: 14)
    }

    private var previewTile: some View {
        let dark = colorSchemeIsDark
        let image = WidgetBackgroundStore.shared.cropped(
            dark: dark,
            aspect: familyAspect,
            widthRatio: familyWidthRatio,
            position: position
        )
        let height: CGFloat = familyIndex == 0 ? 150 : 150 / 1.03

        return ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                Color.black.opacity(0.28)
            } else {
                LinearGradient(
                    colors: [Color(red: 0.05, green: 0.11, blue: 0.16), Color(red: 0.02, green: 0.05, blue: 0.09)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text("💩").font(.system(size: 10))
                    Text("踩屎大王")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                }
                Text(previewElapsed)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                if image == nil {
                    Text("未设置截图，使用默认渐变")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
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
        let remaining = (last.addingTimeInterval(Double(store.intervalDays) * 86400)).timeIntervalSinceNow
        return remaining <= 0 ? "已超时 \(LitterFormat.dayCountdown(remaining))"
                              : "还有 \(LitterFormat.dayCountdown(remaining))"
    }

    private var colorSchemeIsDark: Bool {
        previewDark
    }

    private var footerCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("为什么要截图")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.7))
            Text("iOS 15 的 WidgetKit 不支持真透明，想法是把截图里的对应区域当作背景贴上去，视觉上与桌面融为一体。位置选错会看出接缝，多试几次即可。")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.45))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 20, tint: .white.opacity(0.06), padding: 14)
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
