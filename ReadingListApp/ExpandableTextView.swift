//
//  ExpandableTextView.swift
//  ReadingListApp
//
//  Created by Benia Morgan-Ware on 12/13/26.
//

import SwiftUI

// Text that shows a few lines with a "Read more" button, only when the text is actually cut off
struct ExpandableText: View {
    let text: String
    var collapsedLineLimit: Int = 5
    
    @State private var isExpanded = false
    @State private var fullHeight: CGFloat = 0
    @State private var collapsedHeight: CGFloat = 0
    
    // True when the full text is taller than the collapsed version (i.e. lines were cut off)
    private var isTruncated: Bool { fullHeight > collapsedHeight + 1 }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text)
                .lineSpacing(4)
                .lineLimit(isExpanded ? nil : collapsedLineLimit)
                .background {
                    // Two invisible copies of the text, measured to see if anything is cut off.
                    // One is limited to the collapsed line count, the other is full length.
                    ZStack {
                        Text(text)
                            .lineSpacing(4)
                            .lineLimit(collapsedLineLimit)
                            .fixedSize(horizontal: false, vertical: true)
                            .onGeometryChange(for: CGFloat.self) { proxy in
                                proxy.size.height
                            } action: { newHeight in
                                collapsedHeight = newHeight
                            }
                        
                        Text(text)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                            .onGeometryChange(for: CGFloat.self) { proxy in
                                proxy.size.height
                            } action: { newHeight in
                                fullHeight = newHeight
                            }
                    }
                    .hidden()
                }
            
            if isTruncated {
                Button(isExpanded ? "Show less" : "Read more") {
                    withAnimation(.easeInOut) {
                        isExpanded.toggle()
                    }
                }
                .font(.subheadline.weight(.semibold))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Long Description") {
    VStack(alignment: .leading, spacing: 40) {
        ExpandableText(text: String(repeating: "This is a long book description that goes on and on. ", count: 20))
    }
    .padding()
}
#Preview("Short Description") {
    VStack(alignment: .leading, spacing: 40) {
        ExpandableText(text: "A short description.")
    }
    .padding()
}
