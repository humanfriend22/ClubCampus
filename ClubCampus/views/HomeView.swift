import FirebaseAuth
//
//  HomeView.swift
//  ClubCampus
//
//  Created by Saketh C on 1/19/26.
//
import SwiftUI

// MARK: - Models
struct UnifiedMeeting: Identifiable {
    let id = UUID()
    let clubId: String
    let clubName: String
    let meetingTitle: String
    let date: Date
    let location: String
}

// MARK: - Home View
struct HomeView: View {
    @EnvironmentObject var dataManager: DataManager

    // Updated to use your specific user document filter logic
    var favoriteClubs: [Club] {
        // 1. Use the published user object from DataManager
        guard let uid = dataManager.auth.user?.uid,
            let userDoc = dataManager.users[uid]
        else { return [] }

        // 2. Filter the published clubs array
        return dataManager.clubs.filter { club in
            userDoc.favorites.contains(club.id ?? "")
        }
    }

    var body: some View {
        NavigationStack {
            // Use List as the main container for everything
            List {
                // MARK: - Section 1: My Clubs
                Section {
                    ForEach(favoriteClubs, id: \.id) { club in
                        NavigationLink(value: club.id ?? "") {
                            Text(club.name)
                        }
                    }
                } header: {
                    HStack(spacing: 4) {
                        Image(systemName: "person.fill")
                        Text("My Clubs")
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                }

                Section {
                    let meetings = getSortedUpcoming(for: favoriteClubs)

                    if meetings.isEmpty {
                        emptyStateCard(
                            message:
                                "No meetings scheduled for your clubs this week."
                        )
                    } else {
                        VStack(spacing: 12) {
                            ForEach(meetings) { meeting in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(meeting.clubName)
                                            .font(.headline)
                                        Text(meeting.meetingTitle)
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                        Text(
                                            meeting.date.formatted(
                                                date: .abbreviated,
                                                time: .shortened
                                            )
                                        )
                                        .font(.caption2)
                                        .foregroundColor(.blue)
                                    }
                                    Spacer()
                                    Text(meeting.location)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                                .background(Color(.secondarySystemBackground))
                                .cornerRadius(12)
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                } header: {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                        Text("Upcoming")
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Home")
            .navigationDestination(for: String.self) { selectedId in
                ClubView(clubId: selectedId)
            }
        }
    }

    // MARK: - Logic Helpers

    private func getSortedUpcoming(for favoriteClubs: [Club])
        -> [UnifiedMeeting]
    {
        var allMeetings: [UnifiedMeeting] = []
        let now = Date()
        let oneWeekFromNow =
            Calendar.current.date(byAdding: .day, value: 7, to: now) ?? now

        for club in favoriteClubs {
            // Add Singular Events
            for event in club.singularMeetings where event.date >= now {
                allMeetings.append(
                    UnifiedMeeting(
                        clubId: club.id!,
                        clubName: club.name,
                        meetingTitle: event.title,
                        date: event.date,
                        location: event.location
                    )
                )
            }

            // Add Next Occurrence of Recurring Meetings
            for meeting in club.recurringMeetings {
                if let nextDate = meeting.nextDate, nextDate <= oneWeekFromNow {
                    allMeetings.append(
                        UnifiedMeeting(
                            clubId: club.id!,
                            clubName: club.name,
                            meetingTitle: "Weekly Meeting",
                            date: nextDate,
                            location: meeting.location
                        )
                    )
                }
            }
        }
        return allMeetings.sorted { $0.date < $1.date }
    }

    private func emptyStateCard(message: String) -> some View {
        VStack(alignment: .leading) {
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }

}
