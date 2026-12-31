import SwiftUI
import Combine

struct RecordView: View {
    @EnvironmentObject private var store: LitterStore
    @EnvironmentObject private var toast: ToastCenter
    @State private var now = Date()
    @State private var note = ""
    @State private var showNoteField = false

    private let ticker = Timer.publish(every: 20, on: .main, in: .common).autoconnect()

    private var elapsed: TimeInterval? {
        guard let last = store.lastDate else { return nil }
        return now.timeIntervalSince(last)
    }

    private var remaining: TimeInterval? {
        guard let next = store.nextDate else { return nil }
        return next.timeIntervalSince(now)
    }

    var body: some View {
        ZStack {
            background

            ScrollView {
                VStack(spacing: 18) {
                    headerCard
                    countCard
                    actionButton
                    intervalCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 36)
            }
        }
        .onReceive(ticker) { now = $0 }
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

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("CatLitter")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Text(store.isOverdue ? "该换了" : "状态正常")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(store.isOverdue ? .orange : .cyan)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule().fill(
                            (store.isOverdue ? Color.orange : Color.cyan).opacity(0.16)
                        )
                    )
            }

            Text(elapsedText)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.62))

            if let remaining {
                Text(remainingText(remaining))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(remaining <= 0 ? .orange : .white.opacity(0.5))
            } else {
                Text("还没有记录，点下面的按钮开始")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(tint: .cyan.opacity(0.14))
    }

    private var countCard: some View {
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
                    Image(systemName: "drop.fill")
                    Text("换好了，记一笔")
                }
            }
            .buttonStyle(LiquidGlassButtonStyle(prominent: true))

            HStack(spacing: 16) {
                Button {
                    withAnimation(Easing.smooth) { showNoteField.toggle() }
                } label: {
                    Label(showNoteField ? "收起备注" : "加备注", systemImage: "text.bubble")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
        }
    }

    private var intervalCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("提醒间隔")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.7))

            Stepper(value: $store.reminderIntervalHours, in: 1.0...72.0, step: 1) {
                Text("每 \(Int(store.reminderIntervalHours)) 小时提醒一次")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(.vertical, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(tint: .purple.opacity(0.14))
    }

    // MARK: - 文案

    private var elapsedText: String {
        guard let elapsed else { return "还没有任何记录" }
        return "距上次换成猫砂 \(LitterFormat.duration(elapsed))"
    }

    private func remainingText(_ remaining: TimeInterval) -> String {
        if remaining <= 0 {
            return "已超时 \(LitterFormat.duration(-remaining))"
        }
        return "下次提醒还有 \(LitterFormat.duration(remaining))"
    }

    private func commit() {
        store.add(note: note.trimmingCharacters(in: .whitespacesAndNewlines))
        note = ""
        withAnimation(Easing.spring) { showNoteField = false }
        toast.show("已记录一次更换")
    }
}
