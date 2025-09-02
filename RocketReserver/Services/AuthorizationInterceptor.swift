//
//  AuthorizationInterceptor.swift
//  RocketReserver
//
//  Created by Brad Woodard on 9/1/25.
//

import Foundation
import Apollo
import ApolloAPI
import KeychainSwift

class AuthorizationInterceptor: ApolloInterceptor {
    public var id: String = UUID().uuidString
    
    func interceptAsync<Operation>(
        chain: any RequestChain,
        request: HTTPRequest<Operation>,
        response: HTTPResponse<Operation>?,
        completion: @escaping (Result<GraphQLResult<Operation.Data>, any Error>) -> Void) where Operation : GraphQLOperation {
            let keychain = KeychainSwift()
            if let token = keychain.get(LoginView.loginKeychainKey) {
                request.addHeader(name: "Authorization", value: token)
            }
            
            chain.proceedAsync(
                request: request,
                response: response,
                interceptor: self,
                completion: completion
            )
    }
}
