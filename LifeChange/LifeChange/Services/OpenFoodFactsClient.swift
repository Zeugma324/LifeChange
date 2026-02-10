import Foundation

struct OFFProduct {
    let barcode: String
    let name: String
    let brands: String?
    let imageURL: String?
    let nutriments: [String: Any]
    let nutrimentsEstimated: [String: Any]?
    let nutritionDataPer: String?
    let servingSize: String?
    let quantity: String?
}

enum OpenFoodFactsError: Error {
    case invalidURL
    case invalidResponse
    case notFound
}

final class OpenFoodFactsClient {
    private let productLimiter: RateLimiter
    private let searchLimiter: RateLimiter
    private let userAgent: String

    init(productLimiter: RateLimiter, searchLimiter: RateLimiter, userAgent: String) {
        self.productLimiter = productLimiter
        self.searchLimiter = searchLimiter
        self.userAgent = userAgent
    }

    func fetchProduct(barcode: String, includeEstimated: Bool, allowV0Fallback: Bool) async throws -> OFFProduct? {
        await productLimiter.wait()
        guard var product = try await fetchProductV2(barcode: barcode) else {
            return nil
        }

        var v0Product: [String: Any]?
        if allowV0Fallback {
            await productLimiter.wait()
            v0Product = try await fetchProductV0(
                barcode: barcode,
                fields: ["nutriments", "nutriments_estimated"]
            )
        }

        var mergedNutriments = product.nutriments
        if let v0Nutriments = v0Product?["nutriments"] as? [String: Any],
           !v0Nutriments.isEmpty {
            // Préfère les valeurs v0 quand disponibles (souvent plus fiables).
            mergedNutriments.merge(v0Nutriments, uniquingKeysWith: { _, v0 in v0 })
        }

        var mergedEstimated = product.nutrimentsEstimated
        let needsEstimated = includeEstimated && (mergedEstimated == nil || mergedEstimated?.isEmpty == true)
        if needsEstimated, let v0Estimated = v0Product?["nutriments_estimated"] as? [String: Any] {
            mergedEstimated = v0Estimated
        }

        product = OFFProduct(
            barcode: product.barcode,
            name: product.name,
            brands: product.brands,
            imageURL: product.imageURL,
            nutriments: mergedNutriments,
            nutrimentsEstimated: mergedEstimated,
            nutritionDataPer: product.nutritionDataPer,
            servingSize: product.servingSize,
            quantity: product.quantity
        )

        return product
    }

    private func fetchProductV2(barcode: String) async throws -> OFFProduct? {
        let fields = [
            "product_name",
            "brands",
            "image_url",
            "nutriments",
            "nutriments_estimated",
            "nutrition_data_per",
            "serving_size",
            "quantity",
            "code"
        ].joined(separator: ",")

        guard let url = URL(string: "\(AppConstants.openFoodFactsV2Base)/product/\(barcode)?fields=\(fields)") else {
            throw OpenFoodFactsError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            return nil
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw OpenFoodFactsError.invalidResponse
        }

        guard let product = json["product"] as? [String: Any] else {
            return nil
        }

        let code = (product["code"] as? String) ?? barcode
        let name = (product["product_name"] as? String) ?? "(Sans nom)"
        let brands = product["brands"] as? String
        let imageURL = product["image_url"] as? String
        let nutriments = product["nutriments"] as? [String: Any] ?? [:]
        let nutrimentsEstimated = product["nutriments_estimated"] as? [String: Any]
        let nutritionDataPer = product["nutrition_data_per"] as? String
        let servingSize = product["serving_size"] as? String
        let quantity = product["quantity"] as? String

        return OFFProduct(
            barcode: code,
            name: name,
            brands: brands,
            imageURL: imageURL,
            nutriments: nutriments,
            nutrimentsEstimated: nutrimentsEstimated,
            nutritionDataPer: nutritionDataPer,
            servingSize: servingSize,
            quantity: quantity
        )
    }

    private func fetchProductV0(barcode: String, fields: [String]) async throws -> [String: Any]? {
        let fieldList = fields.joined(separator: ",")
        guard let url = URL(string: "\(AppConstants.openFoodFactsV0Base)/product/\(barcode).json?fields=\(fieldList)") else {
            throw OpenFoodFactsError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            return nil
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw OpenFoodFactsError.invalidResponse
        }

        guard let product = json["product"] as? [String: Any] else {
            return nil
        }

        return product
    }

    func searchProducts(query: String) async throws -> [OFFProduct] {
        await searchLimiter.wait()
        var components = URLComponents(string: AppConstants.openFoodFactsSearchV1Base)
        components?.queryItems = [
            URLQueryItem(name: "search_terms", value: query),
            URLQueryItem(name: "search_simple", value: "1"),
            URLQueryItem(name: "action", value: "process"),
            URLQueryItem(name: "json", value: "1"),
            URLQueryItem(name: "page_size", value: "25"),
            URLQueryItem(name: "fields", value: "code,product_name,product_name_fr,product_name_en,brands,image_url")
        ]
        guard let url = components?.url else {
            throw OpenFoodFactsError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            return []
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw OpenFoodFactsError.invalidResponse
        }

        guard let products = json["products"] as? [[String: Any]] else {
            return []
        }

        return products.compactMap { product in
            let code = (product["code"] as? String) ?? ""
            let name =
                (product["product_name"] as? String)
                ?? (product["product_name_fr"] as? String)
                ?? (product["product_name_en"] as? String)
                ?? "(Sans nom)"
            let brands = product["brands"] as? String
            let imageURL = product["image_url"] as? String
            let nutriments = product["nutriments"] as? [String: Any] ?? [:]
            let nutritionDataPer = product["nutrition_data_per"] as? String
            let servingSize = product["serving_size"] as? String
            let quantity = product["quantity"] as? String

            return OFFProduct(
                barcode: code,
                name: name,
                brands: brands,
                imageURL: imageURL,
                nutriments: nutriments,
                nutrimentsEstimated: nil,
                nutritionDataPer: nutritionDataPer,
                servingSize: servingSize,
                quantity: quantity
            )
        }
    }
}
