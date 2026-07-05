extension PlanetListItem: CardDisplayable {
	public var title: String {
		return name
	}
	
	public var description: String {
		return climate
	}
	
	public var caption: String {
		return population
	}
	
	public var captionIcon: String? {
		return "person.3.fill"
	}
	
	public var captionLabel: String {
		return "POP: \(caption)"
	}
}
