import SwiftUI

public struct PersonDetailView: View {
	@StateObject var viewModel: SWPersonDetailViewModel = .init()
	
	public var body: some View {
		DetailScaffold(
			title: viewModel.name,
			specsTitle: "Person Specs"
		) {
			InfoRow(label: "Hair color", value: viewModel.hairColor.capitalized)
			InfoRow(label: "Skin color", value: viewModel.skinColor.capitalized)
			InfoRow(label: "Gender", value: viewModel.gender)
		} specs: {
			InfoRow(label: "Height", value: "\(viewModel.height) m")
			InfoRow(label: "Mass", value: viewModel.mass)
		}
	}
}

#Preview {
	NavigationStack {
		PersonDetailView()
			.preferredColorScheme(.dark)
	}
}
