//
//  SearchView.swift
//  MyApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import SwiftUI
import SwiftData

struct SearchView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var savedBooks: [Book]

    @State private var searchText = ""
    @State private var results: [OpenLibraryBook] = []
    @State private var isLoading = false
    @State private var errorMessage: String? = nil

    private let service = OpenLibraryService()

    var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle("Search")
                .searchable(text: $searchText, prompt: "Search for a book")
                .task(id: searchText) {
                    await search()
                }
                .navigationDestination(for: OpenLibraryBook.self) { book in
                    BookDetailView(book: book)
                }
        }
    }

    private func search() async {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !query.isEmpty else {
            results = []
            errorMessage = nil
            isLoading = false
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            try await Task.sleep(for: .milliseconds(400))
            results = try await service.searchBooks(matching: query)
            isLoading = false
        } catch is CancellationError {

        } catch let error as URLError where error.code == .cancelled {

        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
        }
    }

    private func isSaved(_ book: OpenLibraryBook) -> Bool {
        savedBooks.contains { $0.openLibraryKey == book.key }
    }

    // Bookmark adds the book as "Want to read", or removes it if it's already saved
    private func toggleBookmark(for book: OpenLibraryBook) {
        if let existing = savedBooks.first(where: { $0.openLibraryKey == book.key }) {
            modelContext.delete(existing)
        } else {
            modelContext.insert(Book(from: book, status: .wantToRead))
        }
    }

    @ViewBuilder
    private var content: some View {
        if let errorMessage {
            ContentUnavailableView("Couldn't find books",
                                   systemImage: "wifi.exclamationmark",
                                   description: Text(errorMessage))
        } else if isLoading && results.isEmpty {
            ProgressView()
        } else if searchText.isEmpty {
            ContentUnavailableView("Find a book",
                                   systemImage: "magnifyingglass",
                                   description: Text("Search by title or author"))
        } else if results.isEmpty {
            ContentUnavailableView.search(text: searchText)
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(results) { book in
                        NavigationLink(value: book) {
                            BookListRowView(book: book,
                                            isSaved: isSaved(book),
                                            onBookmarkTapped: { toggleBookmark(for: book) })
                        }
                        .buttonStyle(.plain)
                        
                        if book.id != results.last?.id {
                            // Line up the divider with the text, not the cover (60 cover + 14 spacing)
                            Divider()
                                .padding(.leading, 74)
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}

#Preview {
    SearchView()
        .modelContainer(for: Book.self, inMemory: true)
}
