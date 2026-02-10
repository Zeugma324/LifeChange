import Foundation

protocol LLMClient {
    func analyzeMealPhoto(imageData: Data, dishTitle: String?) async throws -> LLMMealAnalysis
    func extractNutritionLabel(imageData: Data) async throws -> LLMNutritionExtraction
    func estimateMealBreakdown(dishTitle: String?, items: [LLMMealItem]) async throws -> LLMMealEstimate
}

enum LLMError: Error {
    case notConfigured
    case invalidResponse(String?)
    case networkError(String?)
}

final class GeminiLLMClient: LLMClient {
    private let apiKeyProvider: () -> String?
    private let session: URLSession
    private let modelName: String

    init(apiKeyProvider: @escaping () -> String?, session: URLSession = .shared, modelName: String = AppConstants.geminiModel) {
        self.apiKeyProvider = apiKeyProvider
        self.session = session
        self.modelName = modelName
    }

    func analyzeMealPhoto(imageData: Data, dishTitle: String?) async throws -> LLMMealAnalysis {
        guard let apiKey = apiKeyProvider(), !apiKey.isEmpty else { throw LLMError.notConfigured }
        let titleLine = dishTitle?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? "Nom du plat (si utile): \(dishTitle!)\n"
            : ""
        let prompt = """
        \(titleLine)Analyse cette photo de repas. Nomme le plat et les ingrédients en français. Réponds en FRANÇAIS. Retourne UNIQUEMENT du JSON valide avec la structure suivante:
        {
          \"dishTitle\": string | null,
          \"items\": [
            {
              \"name\": string,
              \"confidence\": number,
              \"quantityG\": number | null,
              \"quantityConfidence\": number,
              \"fridgeMatchSuggestion\": null,
              \"notes\": string | null
            }
          ],
          \"warnings\": string[] | null
        }
        """

        let text = try await generateContent(prompt: prompt, imageData: imageData, apiKey: apiKey)
        let json = try extractJSONObject(from: text)
        do {
            let decoder = JSONDecoder()
            var payload: LLMMealAnalysisPayload
            do {
                let normalized = wrapJSONArrayIfNeeded(json, key: "items") ?? json
                payload = try decoder.decode(LLMMealAnalysisPayload.self, from: normalized)
            } catch {
                if let sanitized = sanitizeLooseJSONData(from: json) {
                    let normalized = wrapJSONArrayIfNeeded(sanitized, key: "items") ?? sanitized
                    payload = try decoder.decode(LLMMealAnalysisPayload.self, from: normalized)
                } else {
                    throw error
                }
            }

            let items = (payload.items ?? []).map { item in
                LLMMealItem(
                    name: item.name?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
                        ? item.name!.trimmingCharacters(in: .whitespacesAndNewlines)
                        : "Ingrédient",
                    confidence: item.confidence?.value ?? 0,
                    quantityG: item.quantityG?.value,
                    quantityConfidence: item.quantityConfidence?.value ?? 0,
                    fridgeMatchSuggestion: item.fridgeMatchSuggestion,
                    notes: item.notes
                )
            }

            return LLMMealAnalysis(
                dishTitle: payload.dishTitle,
                items: items,
                warnings: payload.warnings
            )
        } catch {
            let snippet = String(data: json, encoding: .utf8) ?? ""
            let trimmed = snippet.prefix(200)
            throw LLMError.invalidResponse("Décodage analyse: \(error.localizedDescription). Extrait: \(trimmed)")
        }
    }

    func extractNutritionLabel(imageData: Data) async throws -> LLMNutritionExtraction {
        guard let apiKey = apiKeyProvider(), !apiKey.isEmpty else { throw LLMError.notConfigured }
        let prompt = """
        Extrait les informations d'une table nutritionnelle. Retourne UNIQUEMENT du JSON valide avec la structure suivante:
        {
          \"productName\": string | null,
          \"nutritionBasis\": string,
          \"servingSizeG\": number | null,
          \"nutrientsPer100g\": {
            \"energyKj\": number | null,
            \"energyKcal\": number | null,
            \"fatG\": number | null,
            \"carbsG\": number | null,
            \"proteinG\": number | null,
            \"fiberG\": number | null,
            \"sugarsG\": number | null,
            \"saltG\": number | null,
            \"sodiumG\": number | null
          },
          \"rawText\": string | null,
          \"confidence\": number,
          \"needsUserReview\": boolean
        }
        """

        let text = try await generateContent(prompt: prompt, imageData: imageData, apiKey: apiKey)
        let json = try extractJSONObject(from: text)
        do {
            return try JSONDecoder().decode(LLMNutritionExtraction.self, from: json)
        } catch {
            throw LLMError.invalidResponse("Décodage nutrition: \(error.localizedDescription)")
        }
    }

    func estimateMealBreakdown(dishTitle: String?, items: [LLMMealItem]) async throws -> LLMMealEstimate {
        guard let apiKey = apiKeyProvider(), !apiKey.isEmpty else { throw LLMError.notConfigured }
        let titleText = dishTitle?.trimmingCharacters(in: .whitespacesAndNewlines)
        let header = titleText?.isEmpty == false ? "Nom du plat: \(titleText!)\n" : ""
        let list = items.map { item in
            if let grams = item.quantityG {
                return "- \(item.name): \(Int(grams)) g"
            }
            return "- \(item.name)"
        }.joined(separator: "\n")

        let prompt = """
        \(header)Estime les calories et macronutriments pour ce plat en te basant sur cette liste d'aliments.
        Nomme le plat et les ingrédients en français. Réponds en FRANÇAIS. Donne des estimations par ingrédient (portion totale), pas par 100g.
        Si une quantité n'est pas donnée, estime-la en grammes.
        \(list)

        Retourne UNIQUEMENT du JSON valide avec la structure suivante:
        {
          \"dishTitle\": string | null,
          \"items\": [
            {
              \"name\": string,
              \"quantityG\": number | null,
              \"energyKcal\": number | null,
              \"proteinG\": number | null,
              \"carbsG\": number | null,
              \"fatG\": number | null,
              \"fiberG\": number | null,
              \"sugarsG\": number | null,
              \"saltG\": number | null
            }
          ],
          \"totals\": {
            \"energyKcal\": number,
            \"proteinG\": number,
            \"carbsG\": number,
            \"fatG\": number,
            \"fiberG\": number,
            \"sugarsG\": number,
            \"saltG\": number,
            \"isIncomplete\": boolean
          }
        }
        """

        let text = try await generateContent(prompt: prompt, imageData: Data(), apiKey: apiKey)
        let json = try extractJSONObject(from: text)
        do {
            let decoder = JSONDecoder()
            var payload: LLMMealEstimatePayload
            do {
                let normalized = wrapJSONArrayIfNeeded(json, key: "items") ?? json
                payload = try decoder.decode(LLMMealEstimatePayload.self, from: normalized)
            } catch {
                if let sanitized = sanitizeLooseJSONData(from: json) {
                    let normalized = wrapJSONArrayIfNeeded(sanitized, key: "items") ?? sanitized
                    payload = try decoder.decode(LLMMealEstimatePayload.self, from: normalized)
                } else {
                    throw error
                }
            }

            let items = (payload.items ?? []).map { item in
                LLMMealEstimateItem(
                    name: item.name,
                    quantityG: item.quantityG?.value,
                    energyKcal: item.energyKcal?.value,
                    proteinG: item.proteinG?.value,
                    carbsG: item.carbsG?.value,
                    fatG: item.fatG?.value,
                    fiberG: item.fiberG?.value,
                    sugarsG: item.sugarsG?.value,
                    saltG: item.saltG?.value
                )
            }

            let totalsPayload = payload.totals
            if let totalsPayload {
                let totalsValues = [
                    totalsPayload.energyKcal?.value,
                    totalsPayload.proteinG?.value,
                    totalsPayload.carbsG?.value,
                    totalsPayload.fatG?.value,
                    totalsPayload.fiberG?.value,
                    totalsPayload.sugarsG?.value,
                    totalsPayload.saltG?.value
                ]
                let isIncomplete = totalsPayload.isIncomplete ?? totalsValues.contains(where: { $0 == nil })

                let totals = MealTotals(
                    energyKcal: totalsPayload.energyKcal?.value ?? 0,
                    proteinG: totalsPayload.proteinG?.value ?? 0,
                    carbsG: totalsPayload.carbsG?.value ?? 0,
                    fatG: totalsPayload.fatG?.value ?? 0,
                    fiberG: totalsPayload.fiberG?.value ?? 0,
                    sugarsG: totalsPayload.sugarsG?.value ?? 0,
                    saltG: totalsPayload.saltG?.value ?? 0,
                    isIncomplete: isIncomplete
                )
                return LLMMealEstimate(dishTitle: payload.dishTitle, items: items, totals: totals)
            }

            let totals = totalsFromEstimatedItems(items)
            return LLMMealEstimate(dishTitle: payload.dishTitle, items: items, totals: totals)
        } catch {
            if let fallback = parseEstimateFromJSON(json) {
                return fallback
            }
            if let sanitized = sanitizeLooseJSONData(from: json), let fallback = parseEstimateFromJSON(sanitized) {
                return fallback
            }
            let snippet = String(data: json, encoding: .utf8) ?? ""
            let trimmed = snippet.prefix(200)
            throw LLMError.invalidResponse("Décodage estimation: \(error.localizedDescription). Extrait: \(trimmed)")
        }
    }

    private func generateContent(prompt: String, imageData: Data, apiKey: String) async throws -> String {
        guard var components = URLComponents(string: "\(AppConstants.geminiAPIBase)/models/\(modelName):generateContent") else {
            throw LLMError.invalidResponse("URL invalide")
        }
        components.queryItems = [URLQueryItem(name: "key", value: apiKey)]
        guard let url = components.url else {
            throw LLMError.invalidResponse("URL invalide")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var parts: [[String: Any]] = [
            [
                "text": prompt
            ]
        ]
        if !imageData.isEmpty {
            parts.insert([
                "inline_data": [
                    "mime_type": "image/jpeg",
                    "data": imageData.base64EncodedString()
                ]
            ], at: 0)
        }

        let body: [String: Any] = [
            "contents": [
                [
                    "parts": parts
                ]
            ],
            "generationConfig": [
                "temperature": 0.2,
                "maxOutputTokens": 8192,
                "responseMimeType": "application/json"
            ]
        ]

        guard JSONSerialization.isValidJSONObject(body) else {
            throw LLMError.invalidResponse("URL invalide")
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw LLMError.networkError("Réponse HTTP invalide")
        }
        guard http.statusCode == 200 else {
            let message = parseErrorMessage(from: data) ?? "Erreur HTTP \(http.statusCode)"
            throw LLMError.networkError(message)
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw LLMError.invalidResponse("Réponse JSON invalide")
        }

        if let errorMessage = parseErrorMessage(from: data) {
            throw LLMError.networkError(errorMessage)
        }

        guard let candidates = json["candidates"] as? [[String: Any]], !candidates.isEmpty else {
            if let feedback = json["promptFeedback"] as? [String: Any],
               let blockReason = feedback["blockReason"] as? String {
                throw LLMError.networkError("Blocage Gemini: \(blockReason)")
            }
            let snippet = String(data: data, encoding: .utf8) ?? ""
            throw LLMError.invalidResponse("Réponse incomplète. Extrait: \(snippet.prefix(200))")
        }

        let candidate = candidates[0]

        if let output = candidate["output"] as? String, !output.isEmpty {
            return output
        }

        if let text = candidate["text"] as? String, !text.isEmpty {
            return text
        }

        if let content = candidate["content"] as? [String: Any] {
            if let parts = content["parts"] as? [[String: Any]] {
                let text = parts.compactMap { $0["text"] as? String }.joined()
                if !text.isEmpty { return text }
            }
            if let text = content["text"] as? String, !text.isEmpty {
                return text
            }
        }

        let snippet = String(data: data, encoding: .utf8) ?? ""
        throw LLMError.invalidResponse("Réponse incomplète. Extrait: \(snippet.prefix(200))")
    }

    private func extractJSONObject(from text: String) throws -> Data {
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```") {
            cleaned = cleaned
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        if let start = cleaned.firstIndex(of: "{"), let end = cleaned.lastIndex(of: "}") {
            cleaned = String(cleaned[start...end])
        } else if let start = cleaned.firstIndex(of: "["), let end = cleaned.lastIndex(of: "]") {
            cleaned = String(cleaned[start...end])
        }

        guard let data = cleaned.data(using: .utf8) else {
            throw LLMError.invalidResponse("Données JSON invalides")
        }
        return data
    }

    private func parseErrorMessage(from data: Data) -> String? {
        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let error = json["error"] as? [String: Any],
            let message = error["message"] as? String
        else {
            return nil
        }
        return message
    }

    private func sanitizeLooseJSONData(from data: Data) -> Data? {
        guard var string = String(data: data, encoding: .utf8) else { return nil }
        string = string.replacingOccurrences(of: ",\\s*([}\\]])", with: "$1", options: .regularExpression)
        string = string.replacingOccurrences(of: "\\bNaN\\b", with: "null", options: .regularExpression)
        string = string.replacingOccurrences(of: "\\bInfinity\\b", with: "null", options: .regularExpression)
        string = string.replacingOccurrences(of: "\\b-Infinity\\b", with: "null", options: .regularExpression)
        return string.data(using: .utf8)
    }

    private func totalsFromEstimatedItems(_ items: [LLMMealEstimateItem]) -> MealTotals {
        var totals = MealTotals(
            energyKcal: 0,
            proteinG: 0,
            carbsG: 0,
            fatG: 0,
            fiberG: 0,
            sugarsG: 0,
            saltG: 0,
            isIncomplete: false
        )
        var hasAny = false

        for item in items {
            if let energy = item.energyKcal { totals.energyKcal += energy; hasAny = true } else { totals.isIncomplete = true }
            if let protein = item.proteinG { totals.proteinG += protein } else { totals.isIncomplete = true }
            if let carbs = item.carbsG { totals.carbsG += carbs } else { totals.isIncomplete = true }
            if let fat = item.fatG { totals.fatG += fat } else { totals.isIncomplete = true }
            if let fiber = item.fiberG { totals.fiberG += fiber } else { totals.isIncomplete = true }
            if let sugars = item.sugarsG { totals.sugarsG += sugars } else { totals.isIncomplete = true }
            if let salt = item.saltG { totals.saltG += salt } else { totals.isIncomplete = true }
        }

        if !hasAny { totals.isIncomplete = true }
        return totals
    }

    private func parseEstimateFromJSON(_ data: Data) -> LLMMealEstimate? {
        guard let object = try? JSONSerialization.jsonObject(with: data, options: [.allowFragments]) else {
            return nil
        }

        if let array = object as? [Any] {
            let items = parseEstimateItems(from: array)
            let totals = totalsFromEstimatedItems(items)
            return LLMMealEstimate(dishTitle: nil, items: items, totals: totals)
        }

        guard let dict = object as? [String: Any] else { return nil }

        let dishTitle = dict["dishTitle"] as? String
        let itemsArray = dict["items"] as? [Any] ?? []
        let items = parseEstimateItems(from: itemsArray)

        if let totalsDict = dict["totals"] as? [String: Any] {
            let totals = MealTotals(
                energyKcal: doubleFromAny(totalsDict["energyKcal"]) ?? 0,
                proteinG: doubleFromAny(totalsDict["proteinG"]) ?? 0,
                carbsG: doubleFromAny(totalsDict["carbsG"]) ?? 0,
                fatG: doubleFromAny(totalsDict["fatG"]) ?? 0,
                fiberG: doubleFromAny(totalsDict["fiberG"]) ?? 0,
                sugarsG: doubleFromAny(totalsDict["sugarsG"]) ?? 0,
                saltG: doubleFromAny(totalsDict["saltG"]) ?? 0,
                isIncomplete: totalsDict["isIncomplete"] as? Bool ?? false
            )
            return LLMMealEstimate(dishTitle: dishTitle, items: items, totals: totals)
        }

        let totals = totalsFromEstimatedItems(items)
        return LLMMealEstimate(dishTitle: dishTitle, items: items, totals: totals)
    }

    private func parseEstimateItems(from array: [Any]) -> [LLMMealEstimateItem] {
        var items: [LLMMealEstimateItem] = []

        for entry in array {
            if let dict = entry as? [String: Any] {
                let name = (dict["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                let item = LLMMealEstimateItem(
                    name: (name?.isEmpty == false) ? name! : "Ingrédient",
                    quantityG: doubleFromAny(dict["quantityG"]),
                    energyKcal: doubleFromAny(dict["energyKcal"]),
                    proteinG: doubleFromAny(dict["proteinG"]),
                    carbsG: doubleFromAny(dict["carbsG"]),
                    fatG: doubleFromAny(dict["fatG"]),
                    fiberG: doubleFromAny(dict["fiberG"]),
                    sugarsG: doubleFromAny(dict["sugarsG"]),
                    saltG: doubleFromAny(dict["saltG"])
                )
                items.append(item)
            } else if let name = entry as? String {
                items.append(
                    LLMMealEstimateItem(
                        name: name,
                        quantityG: nil,
                        energyKcal: nil,
                        proteinG: nil,
                        carbsG: nil,
                        fatG: nil,
                        fiberG: nil,
                        sugarsG: nil,
                        saltG: nil
                    )
                )
            }
        }
        return items
    }

    private func doubleFromAny(_ value: Any?) -> Double? {
        if let doubleValue = value as? Double { return doubleValue }
        if let intValue = value as? Int { return Double(intValue) }
        if let stringValue = value as? String {
            let replaced = stringValue.replacingOccurrences(of: ",", with: ".")
            let cleaned = replaced.filter { ("0"..."9").contains($0) || $0 == "." || $0 == "-" }
            return Double(cleaned)
        }
        return nil
    }

    private func wrapJSONArrayIfNeeded(_ data: Data, key: String) -> Data? {
        guard let object = try? JSONSerialization.jsonObject(with: data, options: [.allowFragments]) else {
            return nil
        }
        if let array = object as? [Any] {
            let wrapper: [String: Any] = [key: array]
            return try? JSONSerialization.data(withJSONObject: wrapper)
        }
        return data
    }
}
