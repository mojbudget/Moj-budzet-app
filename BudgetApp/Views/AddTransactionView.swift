import SwiftUI

struct AddTransactionView: View {
    @EnvironmentObject var store: AppStore

    @State private var merchant: String = ""
    @State private var amountText: String = ""
    @State private var kind: TransactionKind = .expense
    @State private var note: String = ""
    @State private var categoryId: UUID?
    @State private var subcategoryId: UUID?
    @State private var aiSuggested: Bool = false
    @State private var isCategorizing: Bool = false
    @State private var showQR: Bool = false
    @State private var showToast: Bool = false
    @State private var useAICategory: Bool = true

    private let categorizer: AICategorizing = LocalAICategorizer()

    var body: some View {
        NavigationStack {
            Form {
                Section("Трансакција") {
                    TextField("Продавач (на пр. VERO, EVN, Аптека)", text: $merchant)
                        .onChange(of: merchant) { _, _ in scheduleAI() }
                    HStack {
                        TextField("Сума", text: $amountText)
                            .keyboardType(.decimalPad)
                        Text(store.state.currency).foregroundStyle(.secondary)
                    }
                    Picker("Тип", selection: $kind) {
                        ForEach(TransactionKind.allCases, id: \.self) { k in
                            Text(k.rawValue).tag(k)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    Button {
                        save()
                    } label: {
                        Text("Зачувај трансакција")
                            .frame(maxWidth: .infinity)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .padding(.vertical, 8)
                    }
                    .listRowBackground(canSave ? Color.accentColor : Color.gray.opacity(0.3))
                    .disabled(!canSave)
                }

                Section {
                    Button {
                        showQR = true
                    } label: {
                        Label("Скенирај QR од фискална сметка", systemImage: "qrcode.viewfinder")
                    }
                }

                Section {
                    Picker("Категоризација", selection: $useAICategory) {
                        Label("AI", systemImage: "sparkles").tag(true)
                        Text("Рачно").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: useAICategory) { _, newValue in
                        if newValue {
                            runAI()
                        } else {
                            categoryId = nil
                            subcategoryId = nil
                            aiSuggested = false
                        }
                    }

                    if useAICategory {
                        HStack {
                            if isCategorizing {
                                ProgressView().scaleEffect(0.7)
                                Text("AI категоризира...")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            } else if let c = store.category(for: categoryId) {
                                Label(c.name, systemImage: "sparkles")
                                    .foregroundStyle(Color.accentColor)
                                if let s = c.subcategories.first(where: { $0.id == subcategoryId }) {
                                    Text("→ \(s.name)")
                                        .foregroundStyle(.secondary)
                                }
                            } else {
                                Text("Внеси продавач за AI предлог")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    } else {
                        Picker("Категорија", selection: $categoryId) {
                            Text("Избери").tag(UUID?.none)
                            ForEach(store.state.categories) { c in
                                Text(c.name).tag(Optional(c.id))
                            }
                        }
                        if let c = store.category(for: categoryId) {
                            Picker("Поткатегорија", selection: $subcategoryId) {
                                Text("Без").tag(UUID?.none)
                                ForEach(c.subcategories) { s in
                                    Text(s.name).tag(Optional(s.id))
                                }
                            }
                        }
                    }
                }

                Section("Забелешка") {
                    TextField("Опционално", text: $note, axis: .vertical)
                        .onChange(of: note) { _, _ in scheduleAI() }
                }

            }
            .navigationTitle("Внеси")
            .sheet(isPresented: $showQR) {
                QRScannerView { payload in
                    showQR = false
                    let r = FiscalQRParser.parse(payload)
                    merchant = r.merchant
                    amountText = String(format: "%.2f", r.total)
                    runAI()
                }
            }
            .overlay(alignment: .top) {
                if showToast {
                    Text("Зачувано ✓")
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
    }

    private var canSave: Bool {
        !merchant.trimmingCharacters(in: .whitespaces).isEmpty &&
        (Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0) > 0
    }

    private func scheduleAI() {
        // debounce преку Task
        let m = merchant
        let n = note
        Task {
            try? await Task.sleep(nanoseconds: 400_000_000)
            if m == merchant && n == note && !m.isEmpty {
                await runAIAsync()
            }
        }
    }

    private func runAI() {
        Task { await runAIAsync() }
    }

    private func runAIAsync() async {
        isCategorizing = true
        let res = await categorizer.categorize(merchant: merchant, note: note, categories: store.state.categories)
        await MainActor.run {
            if res.confidence > 0.05 {
                self.categoryId = res.categoryId
                self.subcategoryId = res.subcategoryId
                self.aiSuggested = true
            }
            self.isCategorizing = false
        }
    }

    private func save() {
        let amount = Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
        let t = Transaction(
            date: Date(),
            merchant: merchant,
            amount: amount,
            kind: kind,
            categoryId: categoryId,
            subcategoryId: subcategoryId,
            note: note,
            source: "Рачно"
        )
        store.addTransaction(t)
        // reset
        merchant = ""
        amountText = ""
        note = ""
        categoryId = nil
        subcategoryId = nil
        aiSuggested = false
        withAnimation { showToast = true }
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            withAnimation { showToast = false }
        }
    }
}
