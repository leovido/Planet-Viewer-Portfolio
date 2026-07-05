import SwiftUI

public struct PlanetDetailView: View {
	@ObservedObject var viewModel: SWPlanetDetailViewModel
	private let showingMoreInfo: Bool
	
	public init(viewModel: SWPlanetDetailViewModel, showingMoreInfo: Bool = true) {
		self.viewModel = viewModel
		self.showingMoreInfo = showingMoreInfo
	}
	
	public var body: some View {
		DetailScaffold(
			title: viewModel.planetName,
			specsTitle: "Planetary Specifications",
			showingSpecs: showingMoreInfo
		) {
			InfoRow(label: "Climate", value: viewModel.climate.capitalized)
			InfoRow(label: "Terrain", value: viewModel.terrain.capitalized)
			InfoRow(label: "Population", value: viewModel.population)
		} specs: {
			InfoRow(label: "Diameter", value: "\(viewModel.diameter) km")
			InfoRow(label: "Gravity", value: viewModel.gravity)
		}
	}
}

#Preview {
	NavigationStack {
		PlanetDetailView(viewModel: SWPlanetDetailViewModel(planet: .default))
			.preferredColorScheme(.dark)
	}
}
