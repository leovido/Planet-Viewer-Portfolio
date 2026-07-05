extension PersonListItem: CardDisplayable {
	public var title: String {
		return name
	}
	
	public var description: String {
		return "# of films: \(numberOfFilms.description)"
	}
	
	public var caption: String {
		return hairColor
	}
	
	public var captionLabel: String {
		return "Hair: \(caption)"
	}
}
