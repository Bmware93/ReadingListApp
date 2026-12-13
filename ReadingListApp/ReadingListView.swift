//
//  ReadingListView.swift
//  ReadingListApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import SwiftUI
import SwiftData

struct ReadingListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Book.dateAdded, order: .reverse) private var books: [Book]
    
    // nil means "All"
    @State private var selectedStatus: ReadingStatus? = nil
    
    private var filteredBooks: [Book] {
        guard let selectedStatus else { return books }
        return books.filter { $0.status == selectedStatus }
    }
    @ViewBuilder
    private var emptyState: some View {
        if let selectedStatus {
            ContentUnavailableView(selectedStatus.emptyListMessage,
                                   systemImage: selectedStatus.icon,
                                   description: Text("Open a book and change its status to see it here."))
        } else {
            ContentUnavailableView("Your list is empty",
                                   systemImage: "books.vertical",
                                   description: Text("Books you add from Search will show up here."))
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack {
                Picker("Filter", selection: $selectedStatus) {
                    Text("All").tag(ReadingStatus?.none)
                    ForEach(ReadingStatus.allCases, id: \.self) { status in
                        Text(status.shortName).tag(Optional(status))
                    }
                }
                .pickerStyle(.segmented)
                .padding()
                
                if filteredBooks.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(filteredBooks) { book in
                            NavigationLink(value: book.asOpenLibraryBook) {
                                // Only show the badge on "All", since the filter already tells you the status
                                BookListRowView(book: book.asOpenLibraryBook,
                                                status: selectedStatus == nil ? book.status : nil)
                            }
                            // Swipe right to change status. Only shows the statuses the book isn't already in
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                ForEach(ReadingStatus.allCases.filter { $0 != book.status }, id: \.self) { status in
                                    Button(status.menuStatus, systemImage: status.icon) {
                                        book.status = status
                                    }
                                    .tint(swipeTint(for: status))
                                }
                            }
                        }
                        .onDelete(perform: deleteBooks)
                        .onDelete(perform: deleteBooks)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Reading List")
            .navigationDestination(for: OpenLibraryBook.self) { book in
                BookDetailView(book: book)
            }
        }
    }
    
    private func deleteBooks(at offsets: IndexSet) {
        // Grab the books first so deleting doesn't shift the indexes
        let booksToDelete = offsets.map { filteredBooks[$0] }
        for book in booksToDelete {
            modelContext.delete(book)
        }
    }
    private func swipeTint(for status: ReadingStatus) -> Color {
        switch status {
        case .wantToRead:
            return .indigo
        case .reading:
            return .accentColor
        case .finished:
            return .green
        }
    }
}

#Preview {
    ReadingListView()
        .modelContainer(for: Book.self, inMemory: true)
}
