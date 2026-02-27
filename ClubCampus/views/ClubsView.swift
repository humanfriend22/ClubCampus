//
//  ClubsView.swift
//  ClubCampus
//
//  Created by Saketh C on 1/19/26.
//

import SwiftUI

struct ClubEntry: Identifiable {
    let id: String
    let name: String
}

struct ClubsView: View {
    @EnvironmentObject var dataManager: DataManager
    
    var sortedClubs: [ClubEntry] {
        dataManager.clubRegistry.map { ClubEntry(id: $0.key, name: $0.value) }
            .sorted { $0.name < $1.name }
    }

    var body: some View {
        VStack(alignment: .leading) {
            NavigationStack {
                List(sortedClubs) { club in
                    NavigationLink(club.name, value: club.id)
                }
                .navigationTitle("Clubs")
                .navigationDestination(for: String.self) { selectedId in
                    ClubView(clubId: selectedId)
                }
                
           }
        
            Spacer()
        }
    }
}

#Preview {
    ClubsView()
}
