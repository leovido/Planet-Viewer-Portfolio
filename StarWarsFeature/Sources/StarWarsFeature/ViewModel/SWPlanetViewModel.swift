import SwiftUI
import Foundation

extension SWPlanetViewModel {
	public enum Action: Hashable {
		case onAppear
		case refresh
		case selectPlanet(String)
		case didTapPill(Int)
	}
}

@MainActor
public final class SWPlanetViewModel: SWViewModelProtocol, ObservableObject {
	@Published public var model: SWPlanetsResponse = .noop
	@Published public var selectedPlanetDetail: PlanetDetail?
	@Published public var error: SWError?
	@Published public var isLoading: Bool = false
	
	/// Derived from `model` during rendering; no subscription needed.
	public var planetListItems: [PlanetListItem] {
		model.planets.map { PlanetListItem(from: $0) }
	}
	
	var inFlightTasks: [Action: Task<Void, Never>] = [:]
	private let service: SWAPIProvider
	
	deinit {
		inFlightTasks.forEach { $0.value.cancel() }
		inFlightTasks.removeAll()
	}
	
	public init(
		model: SWPlanetsResponse = .noop,
		error: SWError? = nil,
		isLoading: Bool = false,
		service: SWAPIProvider = SWService.live
	) {
		self.model = model
		self.error = error
		self.isLoading = isLoading
		self.service = service
	}
	
	public func dispatch(_ action: Action) async {
		switch action {
		case .onAppear, .didTapPill(0):
			await handleOnAppear()
		case .refresh:
			await handleRefresh()
		case let .selectPlanet(planetId):
			handleSelectPlanet(planetId)
		case .didTapPill(1):
			break
		case .didTapPill:
			fatalError("not implemented")
		}
	}
	
	// MARK: - Action Handlers
	private func handleOnAppear() async {
		await fetchPlanets(.onAppear)
	}
	
	private func handleSelectPlanet(_ planetId: String) {
		selectPlanet(withId: planetId)
	}
	
	private func handleRefresh() async {
		await fetchPlanets(.refresh)
	}
	
	private func selectPlanet(withId id: String) {
		if let planet = model.planets.first(where: { $0.uid == id }) {
			selectedPlanetDetail = PlanetDetail(from: planet.properties)
		}
	}
	
	private func fetchPlanets(_ action: Action) async {
		await withTask(for: action, showLoading: action == .onAppear || action == .refresh) {
			let response = try await self.service.fetchPlanets()
			self.model = response
		}
	}
}
