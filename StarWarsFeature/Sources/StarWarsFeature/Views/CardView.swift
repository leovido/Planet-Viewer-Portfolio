import SwiftUI

/// Single card layout shared by planets, people and films.
/// The per-domain differences (icon, caption formatting) come from
/// the model's `CardDisplayable` conformance.
public struct CardView<Model: CardDisplayable>: View {
	let model: Model
	
	public init(model: Model) {
		self.model = model
	}
	
	public var body: some View {
		VStack(alignment: .leading, spacing: 8) {
			Text(model.title)
				.font(.system(size: 24, weight: .bold, design: .rounded))
				.foregroundStyle(Color.white)
				.background(Color.black)
			
			Text(model.description.uppercased())
				.font(.system(size: 12, weight: .black))
				.foregroundStyle(Color.white)
				.tracking(1.5)
				.padding(4)
				.background(Color.black)
			
			if !model.caption.isEmpty {
				HStack(spacing: 4) {
					if let captionIcon = model.captionIcon {
						Image(systemName: captionIcon)
							.font(.system(size: 10))
					}
					
					Text(model.captionLabel)
						.font(.system(size: 14, weight: .medium))
						.foregroundStyle(Color.white.opacity(0.7))
				}
			}
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		.padding(.vertical, 16)
		.padding(.horizontal, 20)
		.background(
			RoundedRectangle(cornerRadius: 16)
				.strokeBorder(
					LinearGradient(
						colors: [.white.opacity(0.8), .clear],
						startPoint: .topLeading,
						endPoint: .bottomTrailing
					),
					lineWidth: 1
				)
		)
		.cornerRadius(16)
	}
}

#Preview("Planet", traits: .sizeThatFitsLayout) {
	CardView(model: PlanetListItem(from: SWPlanet.default))
		.padding()
		.preferredColorScheme(.dark)
}

#Preview("Person", traits: .sizeThatFitsLayout) {
	CardView(model: PersonListItem(from: SWPeople.default))
		.padding()
		.preferredColorScheme(.dark)
}

#Preview("Film", traits: .sizeThatFitsLayout) {
	CardView(model: FilmListItem(from: NewSWFilm(properties: .default, id: "", description: "", uid: "", v: 1)))
		.padding()
		.preferredColorScheme(.dark)
}
