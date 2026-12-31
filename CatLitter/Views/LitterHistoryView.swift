import SwiftUI

struct LitterHistoryView: View {
    @EnvironmentObject private var store: LitterStore
    @EnvironmentObject private var toast: ToastCenter
    @State private var editing: CatLitterRecord?
    @State private var confirmClear = false

    init() {
        UITableView.appearance().backgroundColor = .clear
        UITableViewCell.appearance().backgroundColor = .clear
        UIScrollView.appearance().backgroundColor = .clear
        UINavigationBar.appearance().backgroundColor = .clear
        UINavigationBar.appearance().isTranslucent = true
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
                ToolbarItem(placement: .navigationBarLeading) {
                    if !store.records.isEmpty {
                        EditButton()
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                    }
                }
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
            Text("💩").font(.system(size: 40))
            Text("还没有记录")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.55))
            Text("回到「记录」页点一次按钮就会出现在这里")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.35))
        }
    }

    private var list: some View {
        List {
            ForEach(store.records) { record in
                row(record)
                    .listRowBackground(card(for: record))
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            store.delete(record)
                            toast.show("已删除", symbol: "trash.fill")
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
            }
            .onMove { source, destination in
                store.move(from: source, to: destination)
            }
            .onDelete { offsets in
                store.delete(at: offsets)
                toast.show("已删除", symbol: "trash.fill")
            }
        }
        .listStyle(.plain)
        .background(Color.clear)
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: 104)
        }
    }

    private func card(for record: CatLitterRecord) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color.cyan.opacity(0.10), Color.clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
        )
        .padding(.vertical, 1)
    }

    private func row(_ record: CatLitterRecord) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(.cyan.opacity(0.16)).frame(width: 34, height: 34)
                Text("💩").font(.system(size: 15))
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(LitterFormat.day(record.date))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.45))
                    Text(LitterFormat.time(record.date))
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .monospacedDigit()
                }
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
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
        .padding(.horizontal, 4)
        .contentShape(Rectangle())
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
