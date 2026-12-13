//
//  BookDetailView.swift
//  MyApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import SwiftUI
import SwiftData

struct BookDetailView: View {
    let book: OpenLibraryBook

    @Environment(\.modelContext) private var modelContext
    @Query private var savedBooks: [Book]

    @State private var bookDescription: String? = nil
    @State private var isLoadingDescription = true

    private let service = OpenLibraryService()

    init(book: OpenLibraryBook) {
        self.book = book
        // Only fetch the saved Book (if any) that matches this search result
        let key = book.key
        _savedBooks = Query(filter: #Predicate<Book> { $0.openLibraryKey == key })
    }

    private var savedBook: Book? { savedBooks.first }

    var body: some View {
        ScrollView {
            VStack {
                cover
                    .frame(width: 250, height: 250)

                Text(book.title)
                    .font(.title)
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.center)
                    .padding(.top)

                Text("\(book.authorDisplay) • \(book.yearDisplay)")
                    .font(.callout)
                    .padding(.bottom)

                statusMenu

                GroupBox {
                    descriptionText
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .padding()
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadDescription()
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private var cover: some View {
        if let coverURL = book.coverURL(size: .large) {
            AsyncImage(url: coverURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFit()
                case .failure:
                    placeholderCover
                default:
                    ProgressView()
                }
            }
        } else {
            placeholderCover
        }
    }

    private var placeholderCover: some View {
        Image(systemName: "book.closed")
            .font(.system(size: 80))
            .foregroundStyle(.secondary)
    }

    private var statusMenu: some View {
        Menu {
            ForEach(ReadingStatus.allCases, id: \.self) { status in
                Button(status.menuStatus, systemImage: status.icon) {
                    setStatus(status)
                }
            }

            if let savedBook {
                Divider()
                Button("Remove from list", systemImage: "trash", role: .destructive) {
                    modelContext.delete(savedBook)
                }
            }
        } label: {
            HStack {
                if let status = savedBook?.status {
                    Label(status.menuStatus, systemImage: status.icon)
                    Image(systemName: "chevron.down")
                } else {
                    Label("Add to list", systemImage: "plus")
                }
            }
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle)
        .padding()
    }

    @ViewBuilder
    private var descriptionText: some View {
        if isLoadingDescription {
            ProgressView()
        } else {
            Text(bookDescription ?? "No description available.")
        }
    }

    // MARK: - Actions

    private func loadDescription() async {
        // Use the saved copy if we already have one
        if let savedBook, !savedBook.bookDescription.isEmpty {
            bookDescription = savedBook.bookDescription
            isLoadingDescription = false
            return
        }

        do {
            let work = try await service.fetchWork(key: book.key)
            bookDescription = work.description
            // Backfill books that were saved from the bookmark button without a description
            if let savedBook, let description = work.description {
                savedBook.bookDescription = description
            }
        } catch {
            bookDescription = nil
        }
        isLoadingDescription = false
    }

    private func setStatus(_ status: ReadingStatus) {
        if let savedBook {
            savedBook.status = status
        } else {
            let newBook = Book(from: book, description: bookDescription ?? "", status: status)
            modelContext.insert(newBook)
        }
    }
}

#Preview {
    NavigationStack {
        BookDetailView(book: OpenLibraryBook(
            key: "/works/OL468431W",
            title: "The Great Gatsby",
            authorNames: ["F. Scott Fitzgerald"],
            firstPublishYear: 1925,
            coverID: 10590366))
    }
    .modelContainer(for: Book.self, inMemory: true)
}
