//
//  Auth.swift
//  ClubCampus
//
//  Created by Saketh C on 1/20/26.
//
import Foundation
import FirebaseAuth
import Combine

// MARK: - 1. Auth Manager (The Logic)
class AuthManager: ObservableObject {
    private var auth: Auth
    @Published var user: User?
    @Published var isLoading = false
    @Published var errorMessage = ""
    
    private var handler: AuthStateDidChangeListenerHandle?
    
    init() {
        auth = Auth.auth()
        handler = auth.addStateDidChangeListener { [weak self] _, user in
            self?.user = user
        }
    }
    
    // Either signs in or signs up the user.
    func authenticate(email: String, password: String, isSignUp: Bool) {
        isLoading = true
        errorMessage = ""
        
        if isSignUp {
            auth.createUser(withEmail: email, password: password) { [weak self] _, error in
                self?.isLoading = false
                if let error = error { self?.errorMessage = error.localizedDescription }
            }
        } else {
            auth.signIn(withEmail: email, password: password) { [weak self] _, error in
                self?.isLoading = false
                if let error = error { self?.errorMessage = error.localizedDescription }
            }
        }
    }
    
    // Sends the reset password
    func resetPassword(email: String, completion: @escaping (Bool) -> Void) {
        auth.sendPasswordReset(withEmail: email) { [weak self] error in
            if let error = error {
                self?.errorMessage = error.localizedDescription
                completion(false)
            } else {
                completion(true)
            }
        }
    }
    
    func signOut() {
        try? auth.signOut()
    }
}
