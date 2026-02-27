//
//  SettingsView.swift
//  ClubCampus
//
//  Created by Saketh C on 1/19/26.
//

import SwiftUI
import FirebaseAuth

struct SettingsView: View {
    @EnvironmentObject var dataManager: DataManager
    
    // State for local editing
    @State private var name: String = ""
    @State private var showingResetAlert = false
    @State private var resetMessage = ""
    @State private var updateFlag = false;

    var body: some View {
        NavigationStack {
            Form {
                // Section 1: Profile Editing
                Section(header: Text("Profile")) {
                    HStack {
                        Text("Name")
                            .foregroundColor(.primary)
                        Spacer()
                        TextField("Enter your name", text: $name)
                            .multilineTextAlignment(.trailing)
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Button("Update Profile Name") {
                            Task {
                                await dataManager.updateName(name: name)
                                updateFlag = true;
                                updateFlag = false;
                            }
                        }
                        .disabled(name.isEmpty || name == (dataManager.users[dataManager.auth.user?.uid ?? ""]?.name ?? "") || updateFlag)
                    }
                    
                }
                
                // Section 2: Account Security
                Section(header: Text("Account Security"), footer: Text("We will send a password reset link to \(dataManager.auth.user?.email ?? "your email").")) {
                    Button {
                        sendPasswordReset()
                    } label: {
                        Label("Send Password Reset Link", systemImage: "envelope.badge")
                    }
                }
                
                // Section 3: Destructive Actions
                Section(content: {
                    Button(role: .destructive) {
                        dataManager.auth.signOut()
                    } label: {
                        HStack {
                            Spacer()
                            Text("Sign Out")
                                .bold()
                            Spacer()
                        }
                    }
                }, footer: {
                    HStack {
                        Spacer()
                        Text("\(dataManager.auth.user?.uid ?? "")")
                    }
                })
            }
            .navigationTitle("Settings")
            .onAppear {
                if let uid = dataManager.auth.user?.uid {
                    name = dataManager.users[uid]?.name ?? ""
                }
            }
            .alert("Account Update", isPresented: $showingResetAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(resetMessage)
            }
        }
    }

    // MARK: - Logic Helpers
    private func sendPasswordReset() {
        if let email = dataManager.auth.user!.email {
            dataManager.auth.resetPassword(email: email) { success in
                resetMessage = success ? "Password reset email sent!" : "Error sending email. Please try again."
                showingResetAlert = true
            }
        }
    }
}
