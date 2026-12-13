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
                    ContentUnavailableView("No books here yet",
                                           systemImage: "books.vertical",
                                           description: Text("Books you add from Search will show up here."))
                } else {
                    List {
                        ForEach(filteredBooks) { book in
                            NavigationLink(value: book.asOpenLibraryBook) {
                                BookListRowView(book: book.asOpenLibraryBook)
                            }
                        }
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
}

#Preview {
    ReadingListView()
        .modelContainer(for: Book.self, inMemory: true)
}
