extension FilmListItem: CardDisplayable {
	public var description: String {
		return director
	}
	
	public var caption: String {
		return releaseDate
	}
	
	public var captionIcon: String? {
		return "film.fill"
	}
}
