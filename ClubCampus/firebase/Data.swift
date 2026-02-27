//
//  Data.swift
//  ClubCampus
//
//  Created by Saketh C on 1/19/26.
//

import Foundation
import SwiftData
import FirebaseAuth
import FirebaseFirestore
import Combine

class UserDocument: Codable {
    @DocumentID var id: String?
    var name: String
    var email: String
    var favorites: [String]
    
    
    init(id: String? = nil, name: String, email: String, favorites: [String]) {
        self.id = id
        self.name = name
        self.email = email
        self.favorites = favorites
    }
}

class RecurringMeeting: Codable {
    var day: Int
    var weeks: [Int]
    var location: String
    
    init(day: Int, weeks: [Int], location: String) {
        self.day = day
        self.weeks = weeks
        self.location = location
    }
}

class SingularMeeting: Codable {
    var title: String
    var date: Date
    var location: String
    
    init(title: String, date: Date, location: String) {
        self.title = title
        self.date = date
        self.location = location
    }
}

class Club: Codable {
    @DocumentID var id: String?
    
    var name: String
    var description: String
    
    var recurringMeetings: [RecurringMeeting]
    var singularMeetings: [SingularMeeting]
    
    var presidents: [String]
    var members: [String]
    
    var advisorName: String
    var advisorEmail: String

    init(id: String? = nil, name: String, description: String, recurringMeetings: [RecurringMeeting], singularMeetings: [SingularMeeting], presidents: [String], members: [String], advisorName: String, advisorEmail: String) {
        self.id = id
        self.name = name
        self.description = description
        self.recurringMeetings = recurringMeetings
        self.singularMeetings = singularMeetings
        self.presidents = presidents
        self.members = members
        self.advisorName = advisorName
        self.advisorEmail = advisorEmail
    }
}

public class Debouncer {
    private let interval: TimeInterval
    private var lastTriggerTime: TimeInterval = 0
    
    public init(seconds: TimeInterval, singleUse: Bool = false) {
        self.interval = seconds
    }

    public func check() -> Bool {
        let now = ProcessInfo.processInfo.systemUptime
        
        if now - lastTriggerTime < interval {
            return false
        }
        
        lastTriggerTime = now
        return true
    }
    
    public func reset() {
        lastTriggerTime = 0
    }
}

struct AppStatus: Codable {
    var admins: [String]
    // CHANGED: Now a Map (ID: Name) instead of a List of Strings
    var clubs: [String: String]
}

@MainActor
class DataManager: ObservableObject {
    public var auth = AuthManager()
    private lazy var db = Firestore.firestore()
    
    private lazy var statusDocumentRef = db.collection("app").document("status")
    
    // CHANGED: Published the registry map for easy UI lookups
    @Published var clubRegistry: [String: String] = [:]
    @Published var isAdmin: Bool = false
    
    private var handler: AuthStateDidChangeListenerHandle?
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        auth.objectWillChange
            .sink { [weak self] _ in
                Task {
                    await self!.initializeApp()
                    self?.objectWillChange.send()
                }
            }
            .store(in: &cancellables)
    }

    func initializeApp() async {
        do {
            let snapshot = try await statusDocumentRef.getDocument()
            guard let status = try? snapshot.data(as: AppStatus.self) else { return }
            
            self.clubRegistry = status.clubs
            
            if let currentUID = auth.user?.uid {
                self.isAdmin = status.admins.contains(currentUID)
                await fetchUsers(uids: [currentUID])
                
                if let currentUser = users[currentUID], !currentUser.favorites.isEmpty {
                    // CHANGED: Now fetching by ID
                    let _ = await fetchClubs(ids: currentUser.favorites)
                }
            }
        } catch {
            print("❌ Init failed: \(error)")
        }
    }
    
    private var favoriteTask: Task<Void, Never>? = nil

    // CHANGED: Accepts clubId now
    func toggleFavorite(clubId: String) {
        guard let uid = auth.user?.uid, let user = users[uid] else { return }
            
        if user.favorites.contains(clubId) {
            user.favorites.removeAll { $0 == clubId }
        } else {
            user.favorites.append(clubId)
        }
        
        // Re-assigning the user to the dictionary forces @Published to fire
        users[uid] = user
        
        favoriteTask?.cancel()
        favoriteTask = Task {
            do {
                try await Task.sleep(for: .seconds(0.5))
                guard !Task.isCancelled else { return }
                
                if let finalFavorites = users[uid]?.favorites {
                    try await db.collection("users").document(uid).updateData([
                        "favorites": finalFavorites
                    ])
                }
            } catch { }
        }
    }
    
    @Published var users: [String: UserDocument] = [:]
    private var userFetchTimestamps: [String: TimeInterval] = [:]
    private let userDebounceInterval: TimeInterval = 60

    @Published var clubs: [Club] = []
    private var clubFetchTimestamps: [String: TimeInterval] = [:]
    private let clubDebounceInterval: TimeInterval = 30

    func fetchUsers(uids: [String]) async {
        let now = ProcessInfo.processInfo.systemUptime
        let uidsToFetch = uids.filter { uid in
            let lastFetch = userFetchTimestamps[uid] ?? 0
            return (now - lastFetch) > userDebounceInterval || users[uid] == nil
        }

        guard !uidsToFetch.isEmpty else { return }

        do {
            let snapshot = try await db.collection("users")
                .whereField(FieldPath.documentID(), in: uidsToFetch)
                .getDocuments()

            for document in snapshot.documents {
                if let user = try? document.data(as: UserDocument.self) {
                    let uid = document.documentID
                    self.users[uid] = user
                    self.userFetchTimestamps[uid] = now
                }
            }
        } catch {
            print("Error batch fetching users: \(error.localizedDescription)")
        }
    }

    // CHANGED: fetchClubs now uses IDs
    func fetchClubs(ids: [String]) async -> [Club] {
        let now = ProcessInfo.processInfo.systemUptime

        let idsToFetch = ids.filter { id in
            let localClub = clubs.first(where: { $0.id == id })
            let lastFetch = clubFetchTimestamps[id] ?? 0
            return (now - lastFetch) > clubDebounceInterval || localClub == nil
        }

        if !idsToFetch.isEmpty {
            do {
                let snapshot = try await db.collection("clubs")
                    .whereField(FieldPath.documentID(), in: idsToFetch)
                    .getDocuments()
                
                print(snapshot.documents[0].data())

                let fetchedClubs = snapshot.documents.compactMap { try? $0.data(as: Club.self) }
                
                print(fetchedClubs)
                
                for club in fetchedClubs {
                    guard let cid = club.id else { continue }
                    clubFetchTimestamps[cid] = now
                    
                    if let index = clubs.firstIndex(where: { $0.id == cid }) {
                        self.clubs[index] = club
                    } else {
                        self.clubs.append(club)
                    }
                }
                
                let allPresidentUIDs = Array(Set(fetchedClubs.flatMap { $0.presidents }))
                if !allPresidentUIDs.isEmpty {
                    await fetchUsers(uids: allPresidentUIDs)
                }
            } catch {
                print("Error batch fetching clubs: \(error.localizedDescription)")
            }
        }

        return ids.compactMap { id in
            clubs.first(where: { $0.id == id })
        }
    }
    
    func updateClub(club: Club) async {
        guard let clubID = club.id else { return }

        let singularData = club.singularMeetings.map { ["title": $0.title, "date": $0.date, "location": $0.location] as [String : Any] }
        let recurringData = club.recurringMeetings.map { ["day": $0.day, "weeks": $0.weeks, "location": $0.location] as [String : Any] }

        do {
            // Update Club Doc
            try await db.collection("clubs").document(clubID).updateData([
                "name": club.name,
                "description": club.description,
                "advisorName": club.advisorName,
                "advisorEmail": club.advisorEmail,
                "singularMeetings": singularData,
                "recurringMeetings": recurringData
            ])
            
            // CHANGED: Also update the Registry Map in the status doc
            try await statusDocumentRef.updateData([
                "clubNames.\(clubID)": club.name
            ])
            
            self.clubRegistry[clubID] = club.name
            
            if let i = clubs.firstIndex(where: { $0.id == clubID }) {
                clubs[i] = club
            }
        } catch {
            print("❌ Error updating document: \(error.localizedDescription)")
        }
    }
    
    func updateName(name: String) async {
        do {
            if let uid = auth.user?.uid, let user = users[uid] {
                try await db.collection("users").document(uid).updateData(["name": name])
                users[uid]?.name = name
            }
        } catch {
            print("❌ Error updating name: \(error.localizedDescription)")
        }
    }
}
