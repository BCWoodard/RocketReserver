import SwiftUI
import RocketReserverAPI
import KeychainSwift
import Apollo

class DetailViewModel: ObservableObject {
    let launchID: RocketReserverAPI.ID
    
    @Published var isShowingLogin = false
    @Published var appAlert: AppAlert?
    @Published var launch: LaunchDetailsQuery.Data.Launch?
    
    init(launchID: RocketReserverAPI.ID) {
        self.launchID = launchID
    }
    
    func loadLaunchDetails(forceReload: Bool = false) {
        guard forceReload || launchID != launch?.id else { return }
        
        // Define the cache policy for launch details
        let cachePolicy: CachePolicy = forceReload ? .fetchIgnoringCacheData : .returnCacheDataElseFetch
        
        Network.shared.apollo.fetch(query: LaunchDetailsQuery(launchId: launchID), cachePolicy: cachePolicy) { [weak self] result in
            switch result {
            case .success(let graphQLResult):
                if let launch = graphQLResult.data?.launch {
                    self?.launch = launch
                }
                if let errors = graphQLResult.errors {
                    self?.appAlert = .errors(errors: errors)
                }
            case .failure(let error):
                self?.appAlert = .errors(errors: [error])
            }
            
        }
    }
    
    func bookOrCancel() {
        guard self.isLoggedIn() else {
            isShowingLogin = true
            return
        }
        
        guard let launch = launch else { return }
        
        launch.isBooked ? cancelTrip(with: launch.id) : bookTrip(with: launch.id)
    }
    
    private func bookTrip(with id: RocketReserverAPI.ID) {
        Network.shared.apollo.perform(mutation: BookTripMutation(id: id)) { [weak self] result in
            switch result {
            case .success(let graphQLResult):
                if let bookingResult = graphQLResult.data?.bookTrips {
                    if bookingResult.success {
                        self?.appAlert = .basic(title: "Success!", message: bookingResult.message ?? "🚀 Trip booked successfully!")
                        self?.loadLaunchDetails(forceReload: true)
                    } else {
                        self?.appAlert = .basic(title: "Oops!", message: bookingResult.message ?? "Unable to reserve trip.")
                    }
                }
                    
                if let errors = graphQLResult.errors {
                    self?.appAlert = .errors(errors: errors)
                }
            case .failure(let error):
                self?.appAlert = .errors(errors: [error])
            }
        }
    }
    
    private func cancelTrip(with id: RocketReserverAPI.ID) {
        Network.shared.apollo.perform(mutation: CancelTripMutation(id: id)) { [weak self] result in
            switch result {
            case .success(let graphQLResult):
                if let cancellationResult = graphQLResult.data?.cancelTrip {
                    if cancellationResult.success {
                        self?.appAlert = .basic(title: "Success!", message: cancellationResult.message ?? "Trip cancelled successfully!")
                        self?.loadLaunchDetails(forceReload: true)
                    } else {
                        self?.appAlert = .basic(title: "Oops!", message: cancellationResult.message ?? "Something went wrong. Please try again later.")
                    }
                }
            case .failure(let error):
                self?.appAlert = .errors(errors: [error])
            }
        }
    }
    
    private func isLoggedIn() -> Bool {
        let keychain = KeychainSwift()
        return keychain.get(LoginView.loginKeychainKey) != nil
    }
}
