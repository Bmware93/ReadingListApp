//
//  BookListRowView.swift
//  MyApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import SwiftUI

struct BookListRowView: View {
    var book: OpenLibraryBook
    var isSaved: Bool = false
    // Shown as a small badge under the author (used on the reading list)
    var status: ReadingStatus? = nil
    // When nil, the bookmark button is hidden (e.g. on the reading list)
    var onBookmarkTapped: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            BookCoverView(url: book.coverURL(size: .medium), width: 60)

            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.headline)
                    .fontDesign(.serif)
                    .lineLimit(2)

                Text(book.authorDisplay)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(book.yearDisplay)
                    .font(.caption)
                    .foregroundStyle(.tertiary)

                if let status {
                    Label(status.menuStatus, systemImage: status.icon)
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.accentColor.opacity(0.15), in: .capsule)
                        .foregroundStyle(Color.accentColor)
                        .padding(.top, 4)
                }
            }
            // Takes up the remaining width so the bookmark sits on the right edge
            .frame(maxWidth: .infinity, alignment: .leading)
            // Read title, author, year (and status) as one item instead of separately
            .accessibilityElement(children: .combine)

            if let onBookmarkTapped {
                Button(action: onBookmarkTapped) {
                    Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                        .font(.title3)
                        .foregroundStyle(isSaved ? Color.accentColor : Color.secondary)
                        .contentTransition(.symbolEffect(.replace))
                }
                // Keeps the bookmark tap separate from the row's navigation tap
                .buttonStyle(.borderless)
                .sensoryFeedback(.selection, trigger: isSaved)
                .accessibilityLabel(isSaved ? "Remove from list" : "Add to list")
            }
        }
        .padding(.vertical, 8)
        .contentShape(.rect)
    }
}

#Preview("With Cover") {
    BookListRowView(book: OpenLibraryBook(
        key: "/works/OL468431W",
        title: "The Great Gatsby",
        authorNames: ["F. Scott Fitzgerald"],
        firstPublishYear: 1925,
        coverID: 10590366),
        onBookmarkTapped: {})
        .padding()
}

#Preview("No Cover") {
    BookListRowView(book: OpenLibraryBook(
        key: "/works/OL123W",
        title: "Harry Potter and the Chamber Of Secrets",
        authorNames: nil,
        firstPublishYear: nil,
        coverID: nil),
        onBookmarkTapped: {})
        .padding()
}

#Preview("Saved with status") {
    BookListRowView(book: OpenLibraryBook(
        key: "/works/OL468431W",
        title: "The Great Gatsby",
        authorNames: ["F. Scott Fitzgerald"],
        firstPublishYear: 1925,
        coverID: 10590366),
        isSaved: true,
        status: .reading,
        onBookmarkTapped: {})
        .padding()
}
