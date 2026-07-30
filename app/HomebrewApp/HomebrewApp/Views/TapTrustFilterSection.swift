import SwiftUI

/// Status picker for narrowing the dedicated tap-trust panel.
struct TapTrustFilterSection: View {
    @Bindable var model: TapTrustPanelModel

    /// Segmented whole-tap trust filter.
    var body: some View {
        Section("Show") {
            Picker("Trust Status", selection: $model.filter) {
                ForEach(TapTrustFilter.allCases) { filter in
                    Text(filter.title)
                        .tag(filter)
                }
            }
            .pickerStyle(.segmented)
        }
    }
}
