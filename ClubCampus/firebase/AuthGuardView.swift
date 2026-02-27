//
//  AuthGuardView.swift
//  ClubCampus
//
//  Created by Saketh C on 1/20/26.
//

import SwiftUI
import FirebaseAuth
import SwiftUI
import FirebaseAuth

// MARK: - 2. Auth Guard View (The Wrapper)
struct AuthGuardView: View {
    @EnvironmentObject var dataManager: DataManager
    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false
    @State private var showResetAlert = false
    @State private var updateFlag = true;
    
    var body: some View {
        if dataManager.auth.user != nil && updateFlag {
            ContentView()
        } else {
            VStack(spacing: 25) {
                Text(isSignUp ? "Create Account" : "ClubCampus")
                    .font(.system(size: 40, weight: .bold))
                
                VStack(spacing: 15) {
                    TextField("Email", text: $email)
                        .textFieldStyle(.roundedBorder)
                        .autocapitalization(.none)
                        .keyboardType(.emailAddress)
                    
                    SecureField("Password", text: $password)
                        .textFieldStyle(.roundedBorder)
                }
                
                if !dataManager.auth.errorMessage.isEmpty {
                    Text(dataManager.auth.errorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                }
                
                Button {
                    dataManager.auth.authenticate(email: email, password: password, isSignUp: isSignUp)
                    if (dataManager.auth.errorMessage.isEmpty) {
                        email = ""
                        password = ""
                        isSignUp = false;
                    }
                } label: {
                    if dataManager.auth.isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text(isSignUp ? "Sign Up" : "Log In").bold()
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
                
                HStack {
                    Button(isSignUp ? "Back to Login" : "Create Account") {
                        isSignUp.toggle()
                    }
                    if !isSignUp {
                        Spacer()
                        Button("Forgot Password?") {
                            dataManager.auth.resetPassword(email: email) { success in
                                if success { showResetAlert = true }
                            }
                        }
                    }
                }
                .font(.footnote)
            }
            .padding(40)
            .alert("Check Email", isPresented: $showResetAlert) {
                Button("OK") { }
            } message: {
                Text("A reset link was sent to \(email)")
            }
        }
    }
}
