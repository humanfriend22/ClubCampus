//
//  WelcomeView.swift
//  ClubCampus
//
//  Created by Saketh C on 1/19/26.
//

import SwiftUI
import FirebaseAuth

struct WelcomeView2: View {
    @AppStorage("school") private var savedSchool = "";
    
    @AppStorage("email") private var emailText = ""
    
    @State private var searchText = ""
    @State private var selectedSchool: String = ""
    
    let allSchools = ["Dublin High School", "Emerald High School", "Dougherty Valley High School", "California High School", "Foothill High School"]
     
    // Logic to filter and then limit to only 5 results
    var limitedResults: [String] {
        let filtered = allSchools.filter { school in
            searchText.isEmpty ? true : school.localizedCaseInsensitiveContains(searchText)
        }
        return Array(filtered.prefix(5)) // Only takes the first 5
    }
    
    func handleSendEmailLink() {
        
    }
    
    var body: some View {
            ScrollView {
                VStack(spacing: 20) {
                    // 1. Header Content
                    Text("Welcome to ClubCampus")
                        .font(.title2.bold())
                    
                    
                    if Auth.auth().currentUser == nil {
                        VStack(alignment: .leading) {
                            Text("Verify Email")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            HStack {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(.gray)
                                TextField("Enter your email...", text: $emailText)
                            }
                            .padding(10)
                            .background(Color(.systemGray6))
                            .cornerRadius(10)
                            
                            HStack(alignment: .top) {
                                Button (action: handleSendEmailLink) {
                                    Text("Send Email Link")
                                }
                                .disabled(selectedSchool == "")
                                .buttonStyle(.glassProminent)
                                .buttonSizing(.flexible)
                            }
                            
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(15)
                        .shadow(color: .black.opacity(0.05), radius: 10)
                    } else {
                        // 2. Custom Search Bar
                        VStack(alignment: .leading) {
                            Text("Select School")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            HStack {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(.gray)
                                TextField("Search schools...", text: $searchText)
                            }
                            .padding(10)
                            .background(Color(.systemGray6))
                            .cornerRadius(10)
                            
                            VStack(spacing: 0) {
                                ForEach(limitedResults, id: \.self) { school in
                                    Button(action: {
                                        if (selectedSchool == school) {
                                            selectedSchool = ""
                                        } else {
                                            selectedSchool = school
                                        }
                                    }) {
                                        HStack {
                                            Text(school)
                                                .foregroundColor(.primary)
                                            Spacer()
                                            if selectedSchool == school {
                                                Image(systemName: "checkmark")
                                                    .font(.caption.bold())
                                            }
                                        }
                                        .padding(.vertical, 12)
                                        .padding(.horizontal, 10)
                                    }
                                    Divider()
                                }
                            }
                            .background(Color(.secondarySystemBackground))
                            .cornerRadius(10)
                            
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(15)
                        .shadow(color: .black.opacity(0.05), radius: 10)
                        
                        HStack(alignment: .top) {
                            Button (action: {
                                savedSchool = selectedSchool
                            }) {
                                Text("Continue")
                            }
                            .disabled(selectedSchool == "")
                            .buttonStyle(.glassProminent)
                            .buttonSizing(.flexible)
                        }
                    }
                }
                .padding()
            }
    }
}

#Preview {
    WelcomeView2()
}
