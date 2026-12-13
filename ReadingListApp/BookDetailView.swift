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
            VStack(spacing: 0) {
                header
                    .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 12) {
                    Text("About this book")
                        .font(.title3.bold())
                        .fontDesign(.serif)

                    descriptionText
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
        }
        .background(alignment: .top) {
            backdrop
            // Fixed height so it covers the header area, not the whole screen
                .frame(height: 500)
            // The ScrollView fills the screen, so this can reach behind the status bar
                .ignoresSafeArea(edges: .top)
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadDescription()
        }
    }

    // MARK: - Subviews

    private var header: some View {
        VStack(spacing: 12) {
            BookCoverView(url: book.coverURL(size: .large), width: 180)
                .padding(.top, 24)

            Text(book.title)
                .font(.title2.bold())
                .fontDesign(.serif)
                .multilineTextAlignment(.center)

            Text("\(book.authorDisplay) • \(book.yearDisplay)")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            statusMenu
                .padding(.vertical, 8)
        }
        .padding(.horizontal)
        .frame(maxWidth: .infinity)
    }

    // Blurred, faded copy of the cover that sits behind the header
    @ViewBuilder
    private var backdrop: some View {
        if let url = book.coverURL(size: .medium) {
            // Color.clear sizes itself exactly to the header, so the
            // oversized blurred image gets clipped to the header's bounds
            Color.clear
                .overlay {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                            .blur(radius: 40)
                            .opacity(0.5)
                    } placeholder: {
                        Color.clear
                    }
                }
                .overlay {
                    // Fades the backdrop into the page background
                    LinearGradient(colors: [.clear, Color(.systemBackground)],
                                   startPoint: .center,
                                   endPoint: .bottom)
                }
                .clipped()
        }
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
                        .font(.caption.weight(.semibold))
                } else {
                    Label("Add to list", systemImage: "plus")
                }
            }
            .padding(.horizontal, 8)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .sensoryFeedback(.selection, trigger: savedBook?.status)
    }

    @ViewBuilder
    private var descriptionText: some View {
        if isLoadingDescription {
            ProgressView()
                .frame(maxWidth: .infinity)
        } else if let bookDescription {
            Text(bookDescription)
                .lineSpacing(4)
        } else {
            Text("No description available.")
                .italic()
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Actions

    private func loadDescription() async {
        // Use the saved copy if we already have one
        if let savedBook, !savedBook.bookDescription.isEmpty {
            bookDescription = OpenLibraryBookDetails.clean(savedBook.bookDescription)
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
