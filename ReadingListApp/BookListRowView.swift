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
    // When nil, the bookmark button is hidden (e.g. on the reading list)
    var onBookmarkTapped: (() -> Void)? = nil
    
    var placeholderCover: some View {
        Image(systemName: "book.closed")
            .font(.largeTitle)
            .foregroundStyle(.secondary)
    }
    var body: some View {
        VStack {
            HStack(alignment: .center ,spacing: 5) {
                //change fallback image to placeholder
                if let coverURL = book.coverURL(size: .medium) {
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
                    .frame(width: 120, height: 120)
                } else {
                    placeholderCover
                        .frame(width: 120, height: 120)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(book.title)
                        .font(.title3.bold())
                    
                    Text("\(book.authorDisplay) • \(book.yearDisplay)")
                        .font(.callout)
                        .fontWeight(.medium)
                }
                .padding(.bottom, 25)
                
                Spacer()
                
                if let onBookmarkTapped {
                    Button(action: onBookmarkTapped) {
                        Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                            .font(.title2)
                            .padding(.bottom, 30)
                    }
                    .foregroundStyle(.primary)
                    .accessibilityLabel(isSaved ? "Remove from list" : "Add to list")
                }
                
                Spacer()
                
            }
            
        }
        
    }
}

#Preview("With Cover") {
    BookListRowView(book: OpenLibraryBook(
        key: "/works/OL468431W",
        title: "The Great Gatsby",
        authorNames: ["F. Scott Fitzgerald"],
        firstPublishYear: 1925,
        coverID: 10590366))
}
#Preview("No Cover") {
    BookListRowView(book: OpenLibraryBook(
        key: "/works/OL123W",
        title: "Harry Potter and the Chamber Of Secrets",
        authorNames: nil,
        firstPublishYear: nil,
        coverID: nil))
}

