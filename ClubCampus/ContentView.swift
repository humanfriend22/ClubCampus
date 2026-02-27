//
//  ContentView.swift
//  ClubCampus
//
//  Created by Saketh C on 1/19/26.
//

import SwiftUI
import SwiftData 

struct ContentView: View {
    @AppStorage("school") private var savedSchool = "";
    @AppStorage("email") private var email = "";

    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house")
                }
            
            ClubsView()
                .tabItem {
                    Label("Clubs", systemImage: "list.bullet")
                }
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
    }
}

#Preview {
    ContentView()
}
