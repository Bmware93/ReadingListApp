//
//  BookListRowView.swift
//  MyApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import SwiftUI

struct BookListRowView: View {
    var book: Book
    var body: some View {
        VStack {
            HStack(alignment: .center ,spacing: 5) {
                //change fallback image to placeholder
                Image(book.coverImage ?? "harryPotter")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(book.title)
                        .font(.title3.bold())
                    
                    Text("\(book.author) • \(book.yearPublished)")
                        .font(.callout)
                        .fontWeight(.medium)
                }
                .padding(.bottom, 25)
                
                Spacer()
                
                Button {
                    
                } label: {
                    Image(systemName: "bookmark")
                        .font(.title2)
                        .padding(.bottom, 30)
                }
                .foregroundStyle(.primary)
                
                Spacer()
                
            }
          
        }
       
    }
}

#Preview("Long Title") {
    BookListRowView(book: Book(title: "Harry Potter and the Chamber Of Secrets", author: "J.K Rowling", yearPublished: "1998", description: "Harry investigates mysterious whispers and attacks that leave students magically petrified after a warning about the opening of the Chamber of Secrets.", coverImage: "harryPotter"))
}
#Preview("Short Title") {
    BookListRowView(book: Book(title: "The Great Gatsby", author: "F. Scott Fitzgerald", yearPublished: "1925", description: "Nick befriends his lavishly wealthy neighbor, Jay Gatsby, who throws extravagant parties in a desperate bid to win back his former love, Daisy Buchanan, now married to the arrogant, old-money Tom Buchanan.", coverImage: "theGreatGasby"))
}

