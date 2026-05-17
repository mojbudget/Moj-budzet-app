import Foundation

/// Резултат од автоматска категоризација.
struct CategorizationResult {
    let categoryId: UUID?
    let subcategoryId: UUID?
    let confidence: Double
}

/// Protocol за категоризатор. Default имплементација работи офлајн базирано на клучни
/// зборови дефинирани во самите категории. Истиот protocol може да се имплементира
/// со повик кон Claude API (ClaudeAICategorizer) кога има API клуч.
protocol AICategorizing {
    func categorize(merchant: String, note: String, categories: [Category]) async -> CategorizationResult
}

// MARK: - Локален (офлајн) категоризатор

struct LocalAICategorizer: AICategorizing {
    func categorize(merchant: String, note: String, categories: [Category]) async -> CategorizationResult {
        let haystack = (merchant + " " + note).lowercased()
        var best: (Category, Subcategory, Int)? = nil

        for c in categories {
            for s in c.subcategories {
                var score = 0
                for kw in s.keywords {
                    let k = kw.lowercased()
                    if !k.isEmpty && haystack.contains(k) { score += k.count }
                }
                if score > 0 && (best == nil || score > best!.2) {
                    best = (c, s, score)
                }
            }
        }

        if let b = best {
            return CategorizationResult(categoryId: b.0.id, subcategoryId: b.1.id, confidence: min(1.0, Double(b.2) / 10.0))
        }

        // Fallback: Потреби → прва поткатегорија, ако постои
        if let needs = categories.first(where: { $0.name == "Потреби" }) {
            return CategorizationResult(categoryId: needs.id, subcategoryId: needs.subcategories.first?.id, confidence: 0.1)
        }
        return CategorizationResult(categoryId: categories.first?.id, subcategoryId: nil, confidence: 0.05)
    }
}

/// Стап за Claude API категоризатор. Кога ќе обезбедите API клуч, може да
/// испраќате mercant/note и да добивате JSON со избор на категорија.
/// Имплементацијата треба да го повика Anthropic Messages API и да враќа JSON.
struct ClaudeAICategorizer: AICategorizing {
    let apiKey: String
    let fallback: AICategorizing = LocalAICategorizer()

    func categorize(merchant: String, note: String, categories: [Category]) async -> CategorizationResult {
        // TODO: Повик кон https://api.anthropic.com/v1/messages со модел claude-haiku-4-5
        // Барајте structured JSON одговор: { "category": "...", "subcategory": "..." }
        // Потоа мапирајте кон UUID од categories.
        return await fallback.categorize(merchant: merchant, note: note, categories: categories)
    }
}
