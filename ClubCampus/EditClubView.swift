//
//  EditClubView.swift
//  ClubCampus
//
//  Created by Saketh C on 2/6/26.
//

import SwiftUI

struct EditClubView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var dataManager: DataManager
    let club: Club
    
    @State private var name: String
    @State private var description: String
    @State private var advisorName: String
    @State private var advisorEmail: String
    @State private var singularMeetings: [SingularMeeting]
    @State private var recurringMeetings: [RecurringMeeting]
    
    init(club: Club) {
        self.club = club
        _name = State(initialValue: club.name)
        _description = State(initialValue: club.description)
        _advisorName = State(initialValue: club.advisorName)
        _advisorEmail = State(initialValue: club.advisorEmail)
        _singularMeetings = State(initialValue: club.singularMeetings)
        _recurringMeetings = State(initialValue: club.recurringMeetings)
    }

    var body: some View {
        NavigationStack {
            Form {
                // Section 1: Simple enough to keep here
                Section("Club Identity") {
                    if dataManager.isAdmin {
                        TextField("Name", text: $name)
                    } else {
                        Text(name).foregroundColor(.gray)
                    }
                    VStack(alignment: .leading) {
                        Text("Description").font(.caption).foregroundColor(.secondary)
                        TextEditor(text: $description).frame(minHeight: 100)
                    }
                }
                
                // Section 2: Simple enough to keep here
                Section("Faculty Advisor") {
                    TextField("Name", text: $advisorName)
                    TextField("Email", text: $advisorEmail)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                }
                
                // Section 3: Extracted to Subview
                WeeklyScheduleSection(meetings: $recurringMeetings)
                
                // Section 4: Extracted to Subview
                SingularEventsSection(meetings: $singularMeetings)
            }
            .navigationTitle("Edit Club")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { saveChanges() }.bold() }
            }
        }
    }

    private func saveChanges() {
        // Create a copy of club to modify
        let updatedClub = club
        updatedClub.name = name
        updatedClub.description = description
        updatedClub.advisorName = advisorName
        updatedClub.advisorEmail = advisorEmail
        updatedClub.singularMeetings = singularMeetings
        updatedClub.recurringMeetings = recurringMeetings
        
        Task {
            await dataManager.updateClub(club: updatedClub)
            
            dismiss()
        }
    }
}

// MARK: - Subviews to Fix Compiler Timeout

struct WeeklyScheduleSection: View {
    @Binding var meetings: [RecurringMeeting]
    let daysOfWeek = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    
    var body: some View {
        Section("Weekly Schedule") {
            ForEach(meetings.indices, id: \.self) { index in
                VStack(alignment: .leading) {
                    Picker("Day", selection: $meetings[index].day) {
                        ForEach(1...7, id: \.self) { day in
                            Text(daysOfWeek[day-1]).tag(day)
                        }
                    }
                    HStack {
                        Text("Location")
                        Spacer()
                        TextField("e.g. F-103", text: $meetings[index].location)
                            .multilineTextAlignment(.trailing)
                        Button(role: .destructive) {
                            meetings.remove(at: index)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .onDelete { meetings.remove(atOffsets: $0) }
            
            Button {
                meetings.append(RecurringMeeting(day: 2, weeks: [1,2,3,4], location: "TBD"))
            } label: {
                Label("Add Weekly", systemImage: "calendar.badge.plus")
            }
        }
    }
}

struct SingularEventsSection: View {
    @Binding var meetings: [SingularMeeting]
    
    var body: some View {
        Section("Special Events") {
            ForEach(meetings.indices, id: \.self) { index in
                VStack(alignment: .leading) {
                    TextField("Title", text: $meetings[index].title)
                    DatePicker("Date", selection: $meetings[index].date)
                    TextField("Location", text: $meetings[index].location)
                }
            }
            .onDelete { meetings.remove(atOffsets: $0) }
            
            Button {
                meetings.append(SingularMeeting(title: "New Event", date: Date(), location: "TBD"))
            } label: {
                Label("Add Event", systemImage: "plus.circle")
            }
        }
    }
}
