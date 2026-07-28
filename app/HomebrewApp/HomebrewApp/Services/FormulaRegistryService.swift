import Foundation

/// Public Homebrew formula and cask JSON API client.
nonisolated struct FormulaRegistryService: FormulaRegistryServicing {
    private static let defaultFormulaEndpoint: URL = {
        guard let endpoint = URL(string: "https://formulae.brew.sh/api/formula.json") else {
            preconditionFailure("The Homebrew formula registry endpoint must be a valid URL.")
        }
        return endpoint
    }()

    private static let defaultCaskEndpoint: URL = {
        guard let endpoint = URL(string: "https://formulae.brew.sh/api/cask.json") else {
            preconditionFailure("The Homebrew cask registry endpoint must be a valid URL.")
        }
        return endpoint
    }()

    private let session: URLSession
    private let formulaEndpoint: URL
    private let caskEndpoint: URL

    /// Creates a registry service with injectable networking for tests.
    init(
        session: URLSession = .shared,
        formulaEndpoint: URL = defaultFormulaEndpoint,
        caskEndpoint: URL = defaultCaskEndpoint
    ) {
        self.session = session
        self.formulaEndpoint = formulaEndpoint
        self.caskEndpoint = caskEndpoint
    }

    /// Downloads and decodes the current Homebrew formula and cask catalogs.
    @concurrent func fetchCatalog(forceRefresh: Bool) async throws -> [FormulaRegistryFormula] {
        let cachePolicy: URLRequest.CachePolicy = forceRefresh ? .reloadRevalidatingCacheData : .returnCacheDataElseLoad
        async let formulaData = fetchData(from: formulaEndpoint, cachePolicy: cachePolicy)
        async let caskData = fetchData(from: caskEndpoint, cachePolicy: cachePolicy)
        return try await Self.decodeCatalog(formulaData: formulaData, caskData: caskData)
    }

    /// Decodes both official registry payloads into the shared Discover catalog shape.
    static func decodeCatalog(formulaData: Data, caskData: Data) throws -> [FormulaRegistryFormula] {
        let decoder = JSONDecoder()
        let formulae = try decoder.decode([FormulaRegistryFormula].self, from: formulaData)
        let casks = try decoder.decode([FormulaRegistryCask].self, from: caskData)
        return formulae + casks.map(\.catalogItem)
    }

    /// Fetches one registry payload and validates its HTTP response.
    @concurrent private func fetchData(
        from endpoint: URL,
        cachePolicy: URLRequest.CachePolicy
    ) async throws -> Data {
        var request = URLRequest(url: endpoint, cachePolicy: cachePolicy, timeoutInterval: 30)
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await session.data(for: request)
        try Task.checkCancellation()

        guard let response = response as? HTTPURLResponse else {
            throw FormulaRegistryServiceError.invalidResponse
        }
        guard (200..<300).contains(response.statusCode) else {
            throw FormulaRegistryServiceError.httpStatus(response.statusCode)
        }

        return data
    }
}
