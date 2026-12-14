//
//  ShelfPrototypeView.swift
//  ReadingListApp
//
//  PROTOTYPE: a standalone exploration of the "shelf" direction.
//  Not wired into ContentView and touches none of the app's existing code.
//  Try it from the #Preview at the bottom, or temporarily make
//  ShelfPrototypeView() the root view to feel the tilt on a real device.
//
//  What it demonstrates:
//  - Spine color sampled from each real Open Library cover (Core Image)
//  - Spine width from page count
//  - A Metal cloth shader with a sheen that follows device tilt and scrolling
//  - A Metal ripple + haptic when a finished book lands on the shelf
//  - Zoom transition from spine to the real cover, MeshGradient backdrop
//  - Liquid Glass buttons on iOS 26+, bordered buttons before that
//

import SwiftUI
import CoreImage
import CoreImage.CIFilterBuiltins
import CoreMotion
import UIKit

// MARK: - Model

struct ShelfBook: Identifiable, Hashable {
    let id: String          // Open Library work key
    let title: String
    let author: String
    let pages: Int
    let coverID: Int?
    var spineColor = Color(white: 0.22)
    var spineIsLight = false

    var coverURL: URL? {
        coverID.flatMap { URL(string: "https://covers.openlibrary.org/b/id/\($0)-L.jpg") }
    }

    var smallCoverURL: URL? {
        coverID.flatMap { URL(string: "https://covers.openlibrary.org/b/id/\($0)-S.jpg") }
    }

    /// Wider spine for longer books, clamped so very short and very long books stay readable
    var spineWidth: CGFloat { 18 + CGFloat(min(max(pages, 120), 1000)) / 24 }

    /// Stable 0..<1 value per book. hashValue changes every launch, so build our own
    var seed: Double {
        let n = id.unicodeScalars.reduce(UInt32(7)) { ($0 &* 31) &+ $1.value }
        return Double(n % 1000) / 1000
    }

    var spineHeight: CGFloat { 152 + seed * 40 }
}

private struct ShelfSearchResponse: Decodable {
    let docs: [Doc]

    struct Doc: Decodable {
        let key: String
        let title: String
        let authorName: [String]?
        let coverID: Int?
        let pages: Int?

        enum CodingKeys: String, CodingKey {
            case key, title
            case authorName = "author_name"
            case coverID = "cover_i"
            case pages = "number_of_pages_median"
        }
    }
}

@Observable
final class ShelfPrototypeModel {
    var shelf: [ShelfBook] = []
    var reserve: [ShelfBook] = []
    var isLoading = false
    var failedCount = 0

    // Owned by the model, not the view. A SwiftUI .task is cancelled whenever the
    // view is torn down and rebuilt (Previews do this constantly), which killed every request
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var shaderTask: Task<Void, Never>?

    /// Off until the Metal spine shader is confirmed to compile. If Shelf.metal
    /// isn't in the build, SwiftUI draws nothing for the shaded view, so we fall back to plain spines
    var spineShaderReady = false

    // Searched with the author so Open Library returns the right work first
    private let queries = [
        "Middlemarch George Eliot",
        "Beloved Toni Morrison",
        "Kindred Octavia Butler",
        "Piranesi Susanna Clarke",
        "The Fifth Season N. K. Jemisin",
        "Never Let Me Go Kazuo Ishiguro",
        "Circe Madeline Miller",
        "Homegoing Yaa Gyasi",
        "Persuasion Jane Austen",
        "Klara and the Sun Kazuo Ishiguro",
        "Parable of the Sower Octavia Butler",
        "The Bluest Eye Toni Morrison",
        // Held back so "Finish a book" has something to drop on the shelf
        "Pride and Prejudice Jane Austen",
        "Their Eyes Were Watching God Zora Neale Hurston",
        "Jane Eyre Charlotte Bronte"
    ]
    private let reserveCount = 3

    func load() async {
        guard shelf.isEmpty, !isLoading else { return }
        isLoading = true
        failedCount = 0
        defer { isLoading = false }

        let queries = queries
        let reserveStart = queries.count - reserveCount
        // Query index of each book currently on the shelf, so arrivals land in list order
        var shelfOrder: [Int] = []

        await withTaskGroup(of: (Int, ShelfBook?).self) { group in
            for (index, query) in queries.enumerated() {
                group.addTask {
                    guard let book = await Self.search(query) else { return (index, nil) }
                    return (index, await Self.withSpineColor(book))
                }
            }

            // Show each book as soon as it arrives instead of waiting for all of them
            for await (index, book) in group {
                guard let book else {
                    failedCount += 1
                    continue
                }
                if index >= reserveStart {
                    reserve.append(book)
                } else {
                    let position = shelfOrder.firstIndex { $0 > index } ?? shelfOrder.count
                    shelfOrder.insert(index, at: position)
                    withAnimation(.smooth) {
                        shelf.insert(book, at: position)
                    }
                }
            }
        }

        if failedCount > 0 {
            print("Shelf prototype: \(failedCount) of \(queries.count) books failed to load")
        }
    }

    /// Starts loading once. Safe to call from onAppear every time the view shows up
    func start() {
        if shaderTask == nil {
            shaderTask = Task { await checkSpineShader() }
        }
        guard loadTask == nil, shelf.isEmpty else { return }
        loadTask = Task { await load() }
    }

    private func checkSpineShader() async {
        let shader = ShaderLibrary.shelfSpineMaterial(.float2(40, 160), .float(0), .float(0))
        do {
            try await shader.compile(as: .colorEffect)
            spineShaderReady = true
            print("Shelf prototype: Metal spine shader compiled")
        } catch {
            spineShaderReady = false
            print("Shelf prototype: Metal spine shader unavailable, drawing plain spines. \(error)")
        }
    }

    /// Clears everything and loads again
    func retry() {
        loadTask?.cancel()
        loadTask = nil
        shelf = []
        reserve = []
        start()
    }

    /// Newest finished book goes on the left end of the shelf
    @discardableResult
    func finishNext() -> ShelfBook? {
        guard !reserve.isEmpty else { return nil }
        let book = reserve.removeFirst()
        shelf.insert(book, at: 0)
        return book
    }

    private static func search(_ query: String) async -> ShelfBook? {
        guard var components = URLComponents(string: "https://openlibrary.org/search.json") else { return nil }
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "fields", value: "key,title,author_name,cover_i,number_of_pages_median"),
            URLQueryItem(name: "limit", value: "1")
        ]
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        // Open Library asks apps to identify themselves. Swap in the contact
        // string your OpenLibraryService uses if you keep this prototype around
        request.setValue("ReadingListApp/1.0 (shelf prototype)", forHTTPHeaderField: "User-Agent")
        // Open Library search can stall. Give up on one book rather than hang the shelf
        request.timeoutInterval = 15

        let doc: ShelfSearchResponse.Doc
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                print("Shelf prototype: \"\(query)\" returned HTTP \(http.statusCode)")
                return nil
            }
            guard let first = try JSONDecoder().decode(ShelfSearchResponse.self, from: data).docs.first else {
                print("Shelf prototype: no results for \"\(query)\"")
                return nil
            }
            doc = first
        } catch {
            print("Shelf prototype: \"\(query)\" failed: \(error.localizedDescription)")
            return nil
        }

        return ShelfBook(id: doc.key,
                         title: doc.title,
                         author: doc.authorName?.first ?? "Unknown author",
                         pages: doc.pages ?? 300,
                         coverID: doc.coverID)
    }

    /// Averages the small cover down to one pixel, then nudges it toward a believable cloth color
    private static func withSpineColor(_ book: ShelfBook) async -> ShelfBook {
        guard let url = book.smallCoverURL,
              let result = try? await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 10)),
              let image = CIImage(data: result.0)
        else { return book }

        let filter = CIFilter.areaAverage()
        filter.inputImage = image
        filter.extent = image.extent
        guard let output = filter.outputImage else { return book }

        var pixel = [UInt8](repeating: 0, count: 4)
        CIContext(options: [.workingColorSpace: NSNull()])
            .render(output, toBitmap: &pixel, rowBytes: 4,
                    bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                    format: .RGBA8, colorSpace: nil)

        let average = UIColor(red: CGFloat(pixel[0]) / 255,
                              green: CGFloat(pixel[1]) / 255,
                              blue: CGFloat(pixel[2]) / 255,
                              alpha: 1)
        var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        average.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)

        // Averages come out muddy: lift saturation a little, keep brightness in a cloth-like range
        let spineBrightness = min(max(brightness * 0.85, 0.16), 0.78)
        let spineSaturation = min(saturation * 1.25, 0.75)

        var copy = book
        copy.spineColor = Color(uiColor: UIColor(hue: hue, saturation: spineSaturation,
                                                 brightness: spineBrightness, alpha: 1))
        copy.spineIsLight = spineBrightness > 0.62 && spineSaturation < 0.45
        return copy
    }
}

// MARK: - Device tilt

@Observable
final class ShelfTilt {
    /// Left/right tilt in radians. Stays 0 in the Simulator
    var roll: Double = 0

    @ObservationIgnored private let manager = CMMotionManager()

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            // Updates arrive on the main queue
            MainActor.assumeIsolated {
                self?.roll = motion.attitude.roll
            }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
    }
}

// MARK: - Shelf screen

struct ShelfPrototypeView: View {
    @State private var model = ShelfPrototypeModel()
    @State private var tilt = ShelfTilt()
    @State private var shelfPosition = ScrollPosition(edge: .leading)
    @State private var scrollX: CGFloat = 0
    @State private var viewportWidth: CGFloat = 390
    @State private var landingX: CGFloat = 0
    @State private var landings = 0
    @Namespace private var zoom
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let spacing: CGFloat = 2
    private let margin: CGFloat = 24
    private let shelfHeight: CGFloat = 210

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    Text(subtitle)
                        .font(.system(.title3, design: .serif))
                        .italic()
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, margin)

                    shelf

                    Text("Tilt your phone or scroll the shelf to move the light. Tap a spine to pull the book out.")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, margin)
                }
                .padding(.top, 8)
            }
            .background(Color(red: 0.055, green: 0.05, blue: 0.045))
            .navigationTitle("Shelf")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Finish a book", systemImage: "plus", action: finishBook)
                        .symbolEffect(.bounce, value: landings)
                        .disabled(model.reserve.isEmpty)
                }
            }
            .navigationDestination(for: ShelfBook.self) { book in
                ShelfBookDetail(book: book)
                    .navigationTransition(.zoom(sourceID: book.id, in: zoom))
            }
            .onAppear {
                model.start()
                if !reduceMotion { tilt.start() }
            }
            .onDisappear { tilt.stop() }
            .sensoryFeedback(.impact(weight: .medium), trigger: landings)
        }
        .preferredColorScheme(.dark)
    }

    private var subtitle: String {
        if model.shelf.isEmpty {
            return model.isLoading ? "Pulling books off the shelf…" : "Nothing on the shelf yet"
        }
        let pages = model.shelf.reduce(0) { $0 + $1.pages }
        return "\(model.shelf.count) books, \(pages.formatted()) pages"
    }

    private var shelf: some View {
        let centers = spineCenters()

        return VStack(spacing: 0) {
            ScrollView(.horizontal) {
                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(Array(model.shelf.enumerated()), id: \.element.id) { index, book in
                        NavigationLink(value: book) {
                            ShelfSpineView(book: book,
                                           sheen: sheen(atContentX: centers[index]),
                                           useShader: model.spineShaderReady)
                        }
                        .buttonStyle(.plain)
                        .matchedTransitionSource(id: book.id, in: zoom)
                        .accessibilityLabel("\(book.title) by \(book.author), \(book.pages) pages")
                        .transition(reduceMotion
                                    ? .opacity
                                    : .asymmetric(insertion: .offset(y: -260).combined(with: .opacity),
                                                  removal: .opacity))
                    }
                }
                .frame(height: shelfHeight, alignment: .bottom)
                .padding(.horizontal, margin)
                // On the row of books, not the ScrollView. A layer effect can't render the
                // UIKit-backed ScrollView, which blanked the whole shelf
                .modifier(ShelfRippleEffect(origin: CGPoint(x: landingX, y: shelfHeight - 12),
                                            trigger: landings,
                                            isEnabled: !reduceMotion))
            }
            .scrollIndicators(.hidden)
            .scrollPosition($shelfPosition)
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                geometry.contentOffset.x + geometry.contentInsets.leading
            } action: { _, x in
                scrollX = x
            }
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                geometry.containerSize.width
            } action: { _, width in
                viewportWidth = width
            }

            plank
        }
        .overlay {
            if model.isLoading && model.shelf.isEmpty {
                ProgressView()
            } else if !model.isLoading && model.shelf.isEmpty {
                VStack(spacing: 12) {
                    Text("Couldn't reach Open Library")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Try Again") {
                        model.retry()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    private var plank: some View {
        Rectangle()
            .fill(Color.white.opacity(0.06))
            .frame(height: 8)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(Color.white.opacity(0.16))
                    .frame(height: 0.5)
            }
            .shadow(color: .black.opacity(0.6), radius: 10, y: 8)
            .accessibilityHidden(true)
    }

    /// Center of each spine in the shelf's content coordinates
    private func spineCenters() -> [CGFloat] {
        var x = margin
        return model.shelf.map { book in
            let center = x + book.spineWidth / 2
            x += book.spineWidth + spacing
            return center
        }
    }

    /// The light sits mid-screen and moves with tilt. Spines left of it catch it on their right side, and vice versa
    private func sheen(atContentX x: CGFloat) -> Double {
        let screenX = x - scrollX
        let lightX = viewportWidth / 2 + CGFloat(reduceMotion ? 0 : tilt.roll) * viewportWidth
        let value = (lightX - screenX) / (viewportWidth * 0.5)
        return Double(min(max(value, -1), 1))
    }

    private func finishBook() {
        guard let next = model.reserve.first else { return }
        withAnimation(.smooth) { shelfPosition.scrollTo(edge: .leading) }
        landingX = margin + next.spineWidth / 2
        withAnimation(reduceMotion ? .default : .spring(duration: 0.6, bounce: 0.3)) {
            model.finishNext()
        }
        Task {
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 420))
            landings += 1
        }
    }
}

// MARK: - Spine

private struct ShelfSpineView: View {
    let book: ShelfBook
    let sheen: Double
    let useShader: Bool

    var body: some View {
        let width = book.spineWidth
        let height = book.spineHeight

        ZStack {
            Rectangle().fill(book.spineColor)

            VStack {
                band
                Spacer()
                band
            }
            .padding(.vertical, 10)

            Text(book.title)
                .font(.system(size: width > 30 ? 11 : 9.5, weight: .semibold, design: .serif))
                .textCase(.uppercase)
                .tracking(1.4)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(ink)
                .frame(width: height - 48)
                .rotationEffect(.degrees(90))
        }
        .frame(width: width, height: height)
        .clipShape(Rectangle())
        .colorEffect(ShaderLibrary.shelfSpineMaterial(.float2(width, height),
                                                      .float(sheen),
                                                      .float(book.seed)),
                     isEnabled: useShader)
        .shadow(color: .black.opacity(0.45), radius: 3, x: 2)
    }

    private var band: some View {
        VStack(spacing: 2) {
            Rectangle().frame(height: 0.75)
            Rectangle().frame(height: 0.75)
        }
        .foregroundStyle(ink.opacity(0.7))
    }

    /// Dark ink on light cloth, gilt on everything else
    private var ink: Color {
        book.spineIsLight ? Color(white: 0.14) : Color(red: 0.86, green: 0.76, blue: 0.55)
    }
}

// MARK: - Book detail

private struct ShelfBookDetail: View {
    let book: ShelfBook
    @State private var status = "Finished"

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                AsyncImage(url: book.coverURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Rectangle().fill(book.spineColor)
                }
                .frame(width: 210, height: 315)
                .clipShape(.rect(cornerRadius: 6))
                .shadow(color: .black.opacity(0.5), radius: 24, y: 16)
                .padding(.top, 24)
                .accessibilityHidden(true)

                Text(book.title)
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .multilineTextAlignment(.center)

                Text("\(book.author) · \(book.pages) pages")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    ForEach(["Want", "Reading", "Finished"], id: \.self) { option in
                        Button(option) {
                            withAnimation(.snappy) { status = option }
                        }
                        .fontWeight(status == option ? .semibold : .regular)
                        .shelfGlassButton(prominent: status == option)
                    }
                }
                .tint(book.spineColor.mix(with: .white, by: 0.15))
                .sensoryFeedback(.selection, trigger: status)
                .padding(.top, 8)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity)
        }
        .background { ShelfMeshBackground(base: book.spineColor).ignoresSafeArea() }
        .navigationBarTitleDisplayMode(.inline)
    }
}

private extension View {
    @ViewBuilder
    func shelfGlassButton(prominent: Bool) -> some View {
        if #available(iOS 26.0, *) {
            if prominent { buttonStyle(.glassProminent) } else { buttonStyle(.glass) }
        } else {
            if prominent { buttonStyle(.borderedProminent) } else { buttonStyle(.bordered) }
        }
    }
}

/// Slow-moving mesh built from the book's spine color. Holds still with Reduce Motion on
private struct ShelfMeshBackground: View {
    let base: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let dx = Float(sin(t * 0.22)) * 0.12
            let dy = Float(cos(t * 0.17)) * 0.10

            MeshGradient(width: 3, height: 3, points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, 0.45 + dy], [0.5 + dx, 0.4 - dy], [1, 0.5 + dx],
                [0, 1], [0.5, 1], [1, 1]
            ], colors: [
                base.mix(with: .black, by: 0.2), base, base.mix(with: .black, by: 0.35),
                base.mix(with: .black, by: 0.55), base.mix(with: .white, by: 0.08), base.mix(with: .black, by: 0.6),
                .black, base.mix(with: .black, by: 0.85), .black
            ])
        }
    }
}

// MARK: - Ripple

private struct ShelfRippleEffect<Trigger: Equatable>: ViewModifier {
    var origin: CGPoint
    var trigger: Trigger
    var isEnabled: Bool

    private let duration: TimeInterval = 1.6

    func body(content: Content) -> some View {
        let origin = origin
        let duration = duration
        let isEnabled = isEnabled

        content.keyframeAnimator(initialValue: 0, trigger: trigger) { view, elapsed in
            view.modifier(ShelfRippleModifier(origin: origin,
                                              elapsedTime: elapsed,
                                              duration: duration,
                                              isEnabled: isEnabled))
        } keyframes: { _ in
            MoveKeyframe(0)
            LinearKeyframe(duration, duration: duration)
        }
    }
}

private struct ShelfRippleModifier: ViewModifier {
    var origin: CGPoint
    var elapsedTime: TimeInterval
    var duration: TimeInterval
    var isEnabled: Bool

    var amplitude: Double = 7
    var frequency: Double = 14
    var decay: Double = 6
    var speed: Double = 900

    func body(content: Content) -> some View {
        let shader = ShaderLibrary.shelfRipple(.float2(origin),
                                               .float(elapsedTime),
                                               .float(amplitude),
                                               .float(frequency),
                                               .float(decay),
                                               .float(speed))
        let maxSampleOffset = CGSize(width: amplitude, height: amplitude)
        let active = isEnabled && elapsedTime > 0 && elapsedTime < duration

        content.visualEffect { view, _ in
            view.layerEffect(shader, maxSampleOffset: maxSampleOffset, isEnabled: active)
        }
    }
}

#Preview {
    ShelfPrototypeView()
}
