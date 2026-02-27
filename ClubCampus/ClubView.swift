//
//  ClubView.swift
//  ClubCampus
//
//  Created by Saketh C on 1/30/26.
//

import SwiftUI
import FirebaseAuth
import CoreGraphics

struct SectionView<Content: View>: View {
    let title: String
    let systemImage: String
    let content: Content
    var spacing: CGFloat = 4
    init(title: String, systemImage: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.content = content()
    }
    
    init(title: String, systemImage: String = "", spacing: CGFloat, @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.content = content()
        self.spacing = spacing
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Manual HStack for precise control over icon-to-text spacing
            HStack(spacing: spacing) {
                if (self.systemImage != "") {
                    Image(systemName: systemImage)
                }
                Text(title)
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
            
            content
        }
    }
}

extension RecurringMeeting {
    var nextDate: Date? {
        let calendar = Calendar.current
        let now = Date()
        
        // Find the next occurrence of the specific weekday
        var components = DateComponents()
        components.weekday = self.day // 1 = Sunday, 2 = Monday, etc.
        
        guard let nextOccurrence = calendar.nextDate(after: now, matching: components, matchingPolicy: .nextTime) else {
            return nil
        }
        
        return nextOccurrence
    }
}

struct ClubView: View {
    let clubId: String
    @EnvironmentObject var dataManager: DataManager
    @State private var club: Club?
    @State private var isLoading = true
    @State private var isFavorited = false
    @State private var showEditSheet = false
    
    var canEdit: Bool {
        if (dataManager.isAdmin) { return true };
        guard let currentUID = dataManager.auth.user?.uid, let clubPresidents = club?.presidents else {
            return false
        }
        return clubPresidents.contains(currentUID)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 200)
                } else if let club = club {
                    
                    // 1. About
                    SectionView(title: "About", systemImage: "info.circle") {
                        Text(club.description)
                            .font(.body)
                    }

                    // 2. Upcoming (Unified Look)
                    SectionView(title: "Upcoming", systemImage: "calendar") {
                        VStack(spacing: 12) {
                            // Singular Meetings
                            ForEach(club.singularMeetings, id: \.title) { event in
                                commonMeetingRow(
                                    title: event.title,
                                    date: event.date,
                                    location: event.location
                                )
                            }
                            
                            // Recurring Meetings (Now with calculated dates)
                            ForEach(club.recurringMeetings, id: \.location) { meeting in
                                if let nextDate = meeting.nextDate {
                                    commonMeetingRow(
                                        title: "Weekly Meeting",
                                        date: nextDate,
                                        location: meeting.location
                                    )
                                }
                            }
                        }
                    }

                    // 3. Contacts
                    SectionView(title: "Contacts", systemImage: "person.2.fill") {
                        VStack(spacing: 16) {
                            ForEach(club.presidents, id: \.self) { presidentUID in
                                contactCard(
                                    role: "President",
                                    name: dataManager.users[presidentUID]?.name ?? "Unknown",
                                    email: dataManager.users[presidentUID]?.email ?? "unknown@mydusd.org"
                                )
                            }
                            contactCard(role: "Advisor", name: club.advisorName, email: club.advisorEmail)
                        }
                    }
                }
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(club?.name ?? "Unkown Club").font(.headline).lineLimit(1)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    if (canEdit) {
                        showEditSheet.toggle()
                    } else {
                        isFavorited.toggle();
                        dataManager.toggleFavorite(clubId: clubId);
                    }
                } label: {
                    if (canEdit) {
                        Image(systemName: "pencil")
                            .foregroundColor(.gray)
                    } else {
                        Image(systemName: isFavorited ? "star.fill" : "star")
                            .foregroundColor(isFavorited ? .yellow : .gray)
                    }
                    
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            showEditSheet = false
            Task {
//                await initializeView()
            }
        } content: {
            if (club != nil) {
                EditClubView(club: club!)
            } else {
                Text("Loading club...")
            }
        }
        .task {
            await initializeView()
        }
    }
    
    private func initializeView() async {
        let fetchedClubs = await dataManager.fetchClubs(ids: [clubId])
        if let firstClub = fetchedClubs.first {
            self.club = firstClub
            
            // Set initial favorite state
            if let uid = dataManager.auth.user?.uid {
                self.isFavorited = dataManager.users[uid]?.favorites.contains(firstClub.id!) ?? false
            }
            
            self.isLoading = false
        }
    }

    // MARK: - Unified Row Component
    
    private func commonMeetingRow(title: String, date: Date, location: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text(location)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }

    private func contactCard(role: String, name: String, email: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(role).font(.caption).foregroundColor(.secondary)
            Text(name).font(.title3).bold()
            
            Button {
                UIPasteboard.general.string = email
            } label: {
                Text(email)
                    .font(.subheadline)
                    .foregroundColor(.blue)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}
