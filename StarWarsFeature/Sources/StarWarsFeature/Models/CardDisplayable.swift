/// A model that can be rendered by `CardView`.
///
/// `title`, `description` and `caption` carry the raw values; `captionIcon`
/// and `captionLabel` let conformers customize how the caption line is
/// presented without needing their own card view.
public protocol CardDisplayable {
	var title: String { get }
	var description: String { get }
	var caption: String { get }
	
	/// SF Symbol shown next to the caption, or `nil` for no icon.
	var captionIcon: String? { get }
	/// Fully formatted caption line. Defaults to `caption`.
	var captionLabel: String { get }
}

extension CardDisplayable {
	public var captionIcon: String? { nil }
	public var captionLabel: String { caption }
}
