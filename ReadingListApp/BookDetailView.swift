//
//  BookDetailView.swift
//  MyApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import SwiftUI

struct BookDetailView: View {
    var book: Book
    var body: some View {
        VStack {
            Image(book.coverImage ?? "jameAndTheGiantPeach")
                .resizable()
                .scaledToFit()
                .frame(width: 250, height: 250)
            
            Text(book.title)
                .font(.title)
                .fontWeight(.semibold)
                .padding(.top)
            
            Text("\(book.author) • \(book.yearPublished)")
                .font(.callout)
                .padding(.bottom)
            
            Menu {
                ForEach(ReadingStatus.allCases, id: \.self) { status in
                    Button(status.menuStatus) {
                        book.status = status
                    }
                }
                
            } label: {
                HStack {
                    if book.status == nil {
                        Label("Add to list", systemImage: "plus")
                    } else {
                        Label(book.status!.menuStatus, systemImage: book.status!.icon)
                        Image(systemName: "chevron.down")
                    }
                    
                }
                
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.roundedRectangle)
            .padding()
            
            GroupBox {
                Text(book.bookDescription)
                    .multilineTextAlignment(.center)
                    .padding()
            }
            .padding()
          
        }
        .padding()

    }
}


#Preview {
    BookDetailView(book: Book(title: "James and the Giant Peach", author: "Roald Dahl", yearPublished: "2025", bookDescription: "An orphaned boy named James escapes his cruel aunts using a magical, oversized flying peach and his new insect friends.", coverImage: "jamesAndTheGiantPeach"))
}
