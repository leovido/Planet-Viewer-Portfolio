import SwiftUI

/// Label/value row shared by all detail screens, with an "Unknown" fallback
/// and combined accessibility element.
struct InfoRow: View {
	let label: String
	let value: String
	
	private var displayValue: String {
		value.isEmpty || value == "unknown" ? "Unknown" : value
	}
	
	var body: some View {
		HStack(alignment: .firstTextBaseline) {
			Text(label + ":")
				.font(.headline)
				.foregroundStyle(.secondary)
				.frame(width: 120, alignment: .leading)
				.accessibilitySortPriority(1)
			
			Spacer(minLength: 10)
			
			Text(displayValue)
				.font(.body)
				.foregroundStyle(.primary)
				.multilineTextAlignment(.trailing)
				.accessibilitySortPriority(2)
		}
		.accessibilityElement(children: .combine)
		.accessibilityLabel("\(label): \(displayValue)")
	}
}

/// Layout shared by all detail screens: large title, an info card, and a
/// collapsible "specs" card. The screens provide only their rows.
struct DetailScaffold<Info: View, Specs: View>: View {
	let title: String
	let specsTitle: String
	@State private var showingSpecs: Bool
	private let info: Info
	private let specs: Specs
	
	init(
		title: String,
		specsTitle: String,
		showingSpecs: Bool = true,
		@ViewBuilder info: () -> Info,
		@ViewBuilder specs: () -> Specs
	) {
		self.title = title
		self.specsTitle = specsTitle
		self._showingSpecs = State(initialValue: showingSpecs)
		self.info = info()
		self.specs = specs()
	}
	
	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: 20) {
				HStack {
					Text(title)
						.font(.largeTitle)
						.fontWeight(.bold)
						.foregroundStyle(.primary)
						.accessibilityAddTraits(.isHeader)
					
					Spacer()
				}
				
				VStack(alignment: .leading, spacing: 15) {
					info
				}
				.padding()
				.background {
					RoundedRectangle(cornerRadius: 12)
						.fill(Color(UIColor.secondarySystemBackground))
				}
				
				DisclosureGroup(
					isExpanded: $showingSpecs,
					content: {
						VStack(alignment: .leading, spacing: 15) {
							specs
						}
						.padding(.top, 10)
					},
					label: {
						Text(specsTitle)
							.font(.headline)
							.fontWeight(.semibold)
					}
				)
				.padding()
				.background {
					RoundedRectangle(cornerRadius: 12)
						.fill(Color(UIColor.secondarySystemBackground))
				}
				.accessibilityElement(children: .contain)
				.accessibilityLabel(specsTitle)
				.accessibilityHint("Tap to expand for more technical details")
			}
			.padding()
			.navigationTitle(title)
			.navigationBarTitleDisplayMode(.inline)
		}
		.background(Color(UIColor.systemBackground))
	}
}
