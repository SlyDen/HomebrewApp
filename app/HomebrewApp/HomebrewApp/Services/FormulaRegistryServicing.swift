/// Service contract for loading formulae and casks from the Homebrew registry.
nonisolated protocol FormulaRegistryServicing: Sendable {
    /// Fetches all formulae and casks published by the official Homebrew registry.
    ///
    /// - Parameter forceRefresh: Whether to revalidate cached HTTP data.
    @concurrent func fetchCatalog(forceRefresh: Bool) async throws -> [FormulaRegistryFormula]
}
