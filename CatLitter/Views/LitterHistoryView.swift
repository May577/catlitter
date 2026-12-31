import SwiftUI

struct LitterHistoryView: View {
    @EnvironmentObject private var store: LitterStore
    @EnvironmentObject private var toast: ToastCenter
    @State private var editing: CatLitterRecord?
    @State private var confirmClear = false

    private var grouped: [(day: Date, items: [CatLitterRecord])] {
        var order: [Date] = []
        var map: [Date: [CatLitterRecord]] = [:]
        let calendar = Calendar.current
        for record in store.records {
            let day = calendar.startOfDay(for: record.date)
            if map[day] == nil { order.append(day) }
            map[day, default: []].append(record)
        }
        return order.map { ($0, map[$0] ?? []) }
    }

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.11, blue: 0.16),
                        Color(red: 0.02, green: 0.05, blue: 0.09)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                if store.records.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("历史记录")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        confirmClear = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .disabled(store.records.isEmpty)
                }
            }
            .alert("清空全部记录？", isPresented: $confirmClear) {
                Button("取消", role: .cancel) {}
                Button("清空", role: .destructive) {
                    store.clearAll()
                    toast.show("已清空", symbol: "trash.fill")
                }
            }
            .sheet(item: $editing) { record in
                EditRecordSheet(record: record) { updated in
                    store.update(updated)
                    toast.show("已保存")
                } onDelete: {
                    store.delete(record)
                    toast.show("已删除", symbol: "trash.fill")
                }
            }
        }
        .navigationViewStyle(.stack)
        .toastOverlay()
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 40, weight: .light))
                .foregroundColor(.white.opacity(0.35))
            Text("还没有记录")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.55))
            Text("回到「记录」页点一次按钮就会出现在这里")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.35))
        }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                ForEach(grouped, id: \.day) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(LitterFormat.day(group.day))
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundColor(.white.opacity(0.55))
                            Spacer()
                            Text("\(group.items.count) 次")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.35))
                        }
                        .padding(.horizontal, 4)

                        ForEach(group.items) { record in
                            row(record)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 36)
        }
    }

    private func row(_ record: CatLitterRecord) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(.cyan.opacity(0.16)).frame(width: 34, height: 34)
                Image(systemName: "drop.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.cyan)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(LitterFormat.time(record.date))
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .monospacedDigit()
                if !record.note.isEmpty {
                    Text(record.note)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.45))
                        .lineLimit(2)
                }
            }

            Spacer()

            Button {
                editing = record
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white.opacity(0.45))
                    .padding(6)
            }
            .buttonStyle(.plain)
        }
        .liquidGlass(cornerRadius: 18, tint: .cyan.opacity(0.08), padding: 12)
        .contextMenu {
            Button(role: .destructive) {
                store.delete(record)
                toast.show("已删除", symbol: "trash.fill")
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }
}

private struct EditRecordSheet: View {
    let record: CatLitterRecord
    let onSave: (CatLitterRecord) -> Void
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var date: Date
    @State private var note: String

    init(record: CatLitterRecord,
         onSave: @escaping (CatLitterRecord) -> Void,
         onDelete: @escaping () -> Void) {
        self.record = record
        self.onSave = onSave
        self.onDelete = onDelete
        _date = State(initialValue: record.date)
        _note = State(initialValue: record.note)
    }

    var body: some View {
        NavigationView {
            Form {
                Section("时间") {
                    DatePicker("更换时间", selection: $date, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                        .datePickerStyle(.compact)
                }
                Section("备注") {
                    TextField("写点什么", text: $note)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section {
                    Button(role: .destructive) {
                        onDelete()
                        dismiss()
                    } label: {
                        Label("删除这条记录", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("编辑记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        var updated = record
                        updated.date = date
                        updated.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(updated)
                        dismiss()
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
