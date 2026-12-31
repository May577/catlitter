import SwiftUI
import Combine

struct RecordView: View {
    @EnvironmentObject private var store: LitterStore
    @EnvironmentObject private var toast: ToastCenter
    @State private var now = Date()
    @State private var note = ""
    @State private var showNoteField = false
    @State private var showBackground = false

    private let ticker = Timer.publish(every: 20, on: .main, in: .common).autoconnect()

    private var remaining: TimeInterval? {
        guard let next = store.nextDate else { return nil }
        return next.timeIntervalSince(now)
    }

    private var isOverdue: Bool {
        guard let remaining else { return false }
        return remaining <= 0
    }

    var body: some View {
        ZStack {
            background

            ScrollView {
                VStack(spacing: 18) {
                    countdownCard
                    statsCard
                    actionButton
                    intervalCard
                    backgroundEntry
                    diagnosticsCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 118)
            }
        }
        .onReceive(ticker) { now = $0 }
        .sheet(isPresented: $showBackground) {
            WidgetBackgroundView()
                .environmentObject(store)
                .environmentObject(toast)
        }
        .toastOverlay()
    }

    private var background: some View {
        LinearGradient(
            colors: [
                Color(red: 0.05, green: 0.11, blue: 0.16),
                Color(red: 0.02, green: 0.05, blue: 0.09)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private var countdownCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("💩").font(.system(size: 20))
                Text("踩屎大王")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Text(statusText)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(statusColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(statusColor.opacity(0.16)))
            }

            if let remaining {
                CountdownFlow(
                    countdown: LitterFormat.countdown(remaining),
                    color: isOverdue ? Color(red: 1.0, green: 0.42, blue: 0.42) : .white
                )
                Text(remainingDetail(remaining))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
                if let last = store.lastDate {
                    Text("上次：\(LitterFormat.day(last)) \(LitterFormat.time(last))")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.42))
                }
            } else {
                Text("还没有任何记录")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("点下面的按钮开始")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(tint: isOverdue ? .red.opacity(0.16) : .cyan.opacity(0.14))
    }

    private var statusText: String {
        if store.lastDate == nil { return "未开始" }
        return isOverdue ? "该换了" : "状态正常"
    }

    private var statusColor: Color {
        if store.lastDate == nil { return .white.opacity(0.6) }
        return isOverdue ? Color(red: 1.0, green: 0.45, blue: 0.45) : .cyan
    }

    private func remainingDetail(_ remaining: TimeInterval) -> String {
        if remaining <= 0 {
            return "下次时间已过 \(abs(Int((remaining / 86400).rounded(.up)))) 天，记得换掉"
        }
        return "每隔 \(store.intervalDays) 天提醒一次"
    }

    private var statsCard: some View {
        VStack(spacing: 6) {
            Text("今日次数")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.5))
            NumberFlow(value: store.statistics.today)
                .animation(Easing.spring, value: store.statistics.today)
            HStack(spacing: 18) {
                metric(title: "7 天", value: "\(store.statistics.last7Days)")
                metric(title: "30 天", value: "\(store.statistics.last30Days)")
                metric(title: "累计", value: "\(store.statistics.total)")
            }
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .liquidGlass(tint: .mint.opacity(0.14))
    }

    private func metric(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .monospacedDigit()
            Text(title)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.45))
        }
    }

    private var actionButton: some View {
        VStack(spacing: 10) {
            if showNoteField {
                TextField("备注（可选）", text: $note)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 14, design: .rounded))
                    .padding(.horizontal, 4)
                    .onSubmit { commit() }
            }

            Button {
                commit()
            } label: {
                HStack(spacing: 10) {
                    Text("💩").font(.system(size: 18))
                    Text("换好了，记一笔")
                }
            }
            .buttonStyle(LiquidGlassButtonStyle(prominent: true))

            Button {
                withAnimation(Easing.smooth) { showNoteField.toggle() }
            } label: {
                Label(showNoteField ? "收起备注" : "加备注", systemImage: "text.bubble")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
            }
        }
    }

    private var intervalCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("提醒间隔")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.7))

            Stepper(value: $store.intervalDays, in: 1...365, step: 1) {
                Text("每隔 \(store.intervalDays) 天提醒一次")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(.vertical, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(tint: .purple.opacity(0.14))
    }

    private var backgroundEntry: some View {
        Button {
            showBackground = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "square.on.square.dashed")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.cyan)
                VStack(alignment: .leading, spacing: 2) {
                    Text("小组件透明背景")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                    Text(backgroundSummary)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.45))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.35))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .liquidGlass(cornerRadius: 20, tint: .cyan.opacity(0.1), padding: 14)
        }
        .buttonStyle(.plain)
    }

    private var diagnosticsCard: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("数据诊断")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
            diagnosticRow("App Group", store.isUsingAppGroup ? "可用" : "容器未打通")
            diagnosticRow("容器", store.containerDirectory.path)
            diagnosticRow("浅色截图", WidgetBackgroundStore.shared.hasImage(dark: false) ? "已存" : "缺")
            diagnosticRow("深色截图", WidgetBackgroundStore.shared.hasImage(dark: true) ? "已存" : "缺")
            diagnosticRow("记录数", "\(store.records.count)")
            diagnosticRow("共享间隔", "\(store.intervalDays) 天")
            diagnosticRow("状态文件", LitterStateFile.url.lastPathComponent + (LitterStateFile.read() == nil ? "（缺）" : "（在）"))
            diagnosticRow("裁剪参数", WidgetBackgroundStore.shared.params.debugSummary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 18, tint: .white.opacity(0.05), padding: 12)
    }

    private func diagnosticRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.38))
                .frame(width: 56, alignment: .leading)
            Text(value)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.62))
                .lineLimit(2)
                .truncationMode(.middle)
        }
    }

    private var backgroundSummary: String {
        let store = WidgetBackgroundStore.shared
        let light = store.hasImage(dark: false)
        let dark = store.hasImage(dark: true)
        if light && dark { return "浅色与深色都设好了 · 位置 \(store.position.title)" }
        if light { return "已设置浅色 · 位置 \(store.position.title)" }
        if dark { return "已设置深色 · 位置 \(store.position.title)" }
        return "用主屏截图裁出组件区域，未设置时用深色渐变"
    }

    private func commit() {
        store.add(note: note.trimmingCharacters(in: .whitespacesAndNewlines))
        note = ""
        withAnimation(Easing.spring) { showNoteField = false }
        toast.show("已记录一次更换")
    }
}
