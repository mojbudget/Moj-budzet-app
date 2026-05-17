import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @State private var editing: Category?
    @State private var showNew: Bool = false
    @State private var bankSyncing: Bool = false
    @State private var bankMessage: String?

    var body: some View {
        NavigationStack {
            List {
                Section("Општо") {
                    HStack {
                        Text("Валута")
                        Spacer()
                        TextField("МКД", text: $store.state.currency)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }
                    HStack {
                        Text("Почетна сума")
                        Spacer()
                        TextField("0", value: $store.state.initialBalance, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }

                Section("Категории") {
                    ForEach(store.state.categories) { c in
                        Button { editing = c } label: {
                            HStack {
                                Circle().fill(c.color).frame(width: 14, height: 14)
                                Image(systemName: c.iconName).foregroundStyle(c.color)
                                Text(c.name).foregroundStyle(.primary)
                                Spacer()
                                Text("\(c.subcategories.count) подкат.")
                                    .font(.caption).foregroundStyle(.secondary)
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                            }
                        }
                    }
                    .onDelete { idx in
                        idx.map { store.state.categories[$0].id }.forEach(store.deleteCategory)
                    }
                    Button {
                        showNew = true
                    } label: {
                        Label("Додај категорија", systemImage: "plus.circle.fill")
                    }
                }

                Section {
                    Button {
                        Task { await syncBank() }
                    } label: {
                        HStack {
                            Label("Поврзи банкарска картичка", systemImage: "creditcard.fill")
                            Spacer()
                            if bankSyncing { ProgressView() }
                        }
                    }
                    .disabled(bankSyncing)
                    if let m = bankMessage {
                        Text(m).font(.caption).foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Банка")
                } footer: {
                    Text("Демо поврзување. За продукција, интегрирајте PSD2/Open Banking провајдер (Salt Edge, Tink, TrueLayer) или CSV увоз од e-banking.")
                }

                Section("За апликацијата") {
                    HStack { Text("Верзија"); Spacer(); Text("1.0").foregroundStyle(.secondary) }
                }
            }
            .navigationTitle("Сетинзи")
            .sheet(item: $editing) { c in
                CategoryEditor(category: c)
            }
            .sheet(isPresented: $showNew) {
                CategoryEditor(category: Category(name: "", colorHex: "#9C27B0", iconName: "tag.fill"))
            }
        }
    }

    private func syncBank() async {
        bankSyncing = true
        defer { bankSyncing = false }
        let connector = MockBankConnector()
        let svc = BankSyncService(store: store, connector: connector, categorizer: LocalAICategorizer())
        do {
            try await svc.sync()
            bankMessage = "Успешна синхронизација ✓"
        } catch {
            bankMessage = "Грешка: \(error.localizedDescription)"
        }
    }
}

// MARK: - Category editor

private struct CategoryEditor: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State var category: Category
    @State private var newSubName: String = ""

    private let palette: [String] = ["#4CAF50", "#FF9800", "#2196F3", "#F44336", "#9C27B0", "#00BCD4", "#FFC107", "#795548", "#E91E63"]
    private let icons: [String] = ["cart.fill", "heart.fill", "chart.line.uptrend.xyaxis", "exclamationmark.triangle.fill", "house.fill", "car.fill", "airplane", "fork.knife", "bag.fill", "book.fill", "gamecontroller.fill", "gift.fill"]

    var isNew: Bool { !store.state.categories.contains(where: { $0.id == category.id }) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Основно") {
                    TextField("Име", text: $category.name)
                }
                Section("Боја") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(palette, id: \.self) { hex in
                                Circle()
                                    .fill(Color(hex: hex) ?? .gray)
                                    .frame(width: 32, height: 32)
                                    .overlay(Circle().stroke(.white, lineWidth: category.colorHex == hex ? 3 : 0))
                                    .onTapGesture { category.colorHex = hex }
                            }
                        }.padding(.vertical, 4)
                    }
                }
                Section("Икона") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6)) {
                        ForEach(icons, id: \.self) { ic in
                            Image(systemName: ic)
                                .font(.title3)
                                .frame(width: 40, height: 40)
                                .background(category.iconName == ic ? category.color.opacity(0.3) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                                .foregroundStyle(category.iconName == ic ? category.color : .primary)
                                .onTapGesture { category.iconName = ic }
                        }
                    }
                }
                Section("Поткатегории") {
                    ForEach($category.subcategories) { $sub in
                        VStack(alignment: .leading, spacing: 6) {
                            TextField("Име", text: $sub.name)
                                .font(.headline)
                            TextField("Клучни зборови (одвоени со запирка)", text: Binding(
                                get: { sub.keywords.joined(separator: ", ") },
                                set: { sub.keywords = $0.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } }
                            ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { category.subcategories.remove(atOffsets: $0) }

                    HStack {
                        TextField("Нова поткатегорија", text: $newSubName)
                        Button("Додај") {
                            let n = newSubName.trimmingCharacters(in: .whitespaces)
                            if !n.isEmpty {
                                category.subcategories.append(Subcategory(name: n))
                                newSubName = ""
                            }
                        }
                    }
                }
                if !isNew {
                    Section {
                        Button(role: .destructive) {
                            store.deleteCategory(id: category.id)
                            dismiss()
                        } label: { Label("Избриши категорија", systemImage: "trash") }
                    }
                }
            }
            .navigationTitle(isNew ? "Нова категорија" : "Измени")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Зачувај") {
                        if isNew { store.addCategory(category) } else { store.updateCategory(category) }
                        dismiss()
                    }
                    .disabled(category.name.isEmpty)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Откажи") { dismiss() }
                }
            }
        }
    }
}
