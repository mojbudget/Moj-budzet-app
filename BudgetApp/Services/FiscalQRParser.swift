import Foundation

/// Резултат од парсирање на QR од фискална сметка.
struct FiscalReceipt {
    var merchant: String
    var total: Double
    var date: Date?
    var rawPayload: String
}

/// Парсер за QR кодови од македонски фискални сметки.
///
/// Македонските фискални QR кодови најчесто содржат URL кон УЈП
/// (на пр. https://e-pdd.ujp.gov.mk/...) со query параметри за износ и ДДВ,
/// или JSON payload. Поради тоа што форматот не е еднаков кај сите
/// фискални апарати, овој парсер пробува повеќе стратегии:
/// 1. Ако е URL, ги чита познатите query keys (`total`, `amount`, `iznos`, `s`).
/// 2. Ако содржи JSON, се обидува да го декодира.
/// 3. Ако содржи `key=value` парови одвоени со `|` или `;`, ги парсира.
///
/// За продукција, по scan, URL-то може дополнително да се fetch-а и HTML-от
/// да се парсира за точните производи и продавач.
enum FiscalQRParser {
    static func parse(_ payload: String) -> FiscalReceipt {
        var receipt = FiscalReceipt(merchant: "Непознат продавач", total: 0, date: nil, rawPayload: payload)

        // 1. URL
        if let url = URL(string: payload), let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            if let host = url.host { receipt.merchant = host }
            if let items = comps.queryItems {
                for item in items {
                    let key = item.name.lowercased()
                    let val = item.value ?? ""
                    if ["total", "amount", "iznos", "suma", "s"].contains(key),
                       let d = Double(val.replacingOccurrences(of: ",", with: ".")) {
                        receipt.total = d
                    }
                    if ["merchant", "seller", "prodavac", "m"].contains(key) {
                        receipt.merchant = val
                    }
                    if ["date", "d", "datum"].contains(key) {
                        let f = ISO8601DateFormatter()
                        receipt.date = f.date(from: val)
                    }
                }
            }
            return receipt
        }

        // 2. JSON
        if let data = payload.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let m = obj["merchant"] as? String { receipt.merchant = m }
            if let t = obj["total"] as? Double { receipt.total = t }
            else if let t = obj["total"] as? String, let d = Double(t) { receipt.total = d }
            return receipt
        }

        // 3. key=value парови
        let separators: [Character] = ["|", ";", "\n"]
        for sep in separators where payload.contains(sep) {
            let parts = payload.split(separator: sep)
            for p in parts {
                let kv = p.split(separator: "=", maxSplits: 1)
                guard kv.count == 2 else { continue }
                let k = kv[0].lowercased()
                let v = String(kv[1])
                if ["merchant", "m", "prodavac"].contains(k) { receipt.merchant = v }
                if ["total", "t", "suma", "iznos"].contains(k),
                   let d = Double(v.replacingOccurrences(of: ",", with: ".")) { receipt.total = d }
            }
            break
        }
        return receipt
    }
}
