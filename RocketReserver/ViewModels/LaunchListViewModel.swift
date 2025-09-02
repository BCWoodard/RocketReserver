import SwiftUI
import Apollo
import RocketReserverAPI

class LaunchListViewModel: ObservableObject {
    
    @Published var appAlert: AppAlert?
    @Published var notificationMessage: String?
    @Published var launches = [LaunchListQuery.Data.Launches.Launch]()
    @Published var lastConnection: LaunchListQuery.Data.Launches?
    @Published var activeRequest: Cancellable?
    
    var activeSubscription: Cancellable?
    
    
    init() {
        startSubscription()
    }
    
    // MARK: - Subscriptions
    
    func startSubscription() {
        activeSubscription = Network.shared.apollo.subscribe(subscription: TripsBookedSubscription()) { [weak self] result in
            switch result {
            case .success(let graphQLResult):
                if let tripsBooked = graphQLResult.data?.tripsBooked {
                    self?.handleTripsBooked(value: tripsBooked)
                }
                
                if let errors = graphQLResult.errors {
                    self?.appAlert = .errors(errors: errors)
                }
            case .failure(let error):
                self?.appAlert = .errors(errors: [error])
            }
        }
    }
    
    private func handleTripsBooked(value: Int) {
        var message: String
        switch value {
        case 1:
            message = "A new trip was booked! 🚀"
        case -1:
            message = "A trip was cancelled! 😭"
        default:
            appAlert = .basic(title: "Unexpected Value",
                              message: "Subscription returned an unexpected value: \(value)")
            return
        }
        
        notificationMessage = message
    }
    
    // MARK: - Launch Loading
    
    func loadMoreLaunches(from cursor: String?) {
        self.activeRequest = Network.shared.apollo.fetch(query: LaunchListQuery(cursor: cursor ?? .null)) { [weak self] result in
            self?.activeRequest = nil
            
            switch result {
            case .success(let graphQLResult):
                if let launchConnection = graphQLResult.data?.launches {
                    self?.lastConnection = launchConnection
                    self?.launches.append(contentsOf: launchConnection.launches.compactMap({ $0 }))
                }
                
                if let errors = graphQLResult.errors {
                    self?.appAlert = .errors(errors: errors)
                }
            case .failure(let error):
                self?.appAlert = .errors(errors: [error])
            }
        }
    }
    
    @MainActor
    func loadMoreLaunchesIfTheyExist() {
        // Avoid issuing another request if on is already in flight
        guard activeRequest == nil else { return }
        
        if let connection = lastConnection {
            guard connection.hasMore else { return }
            loadMoreLaunches(from: connection.cursor)
        } else {
            // Initial page
            loadMoreLaunches(from: nil)
        }
    }
}
