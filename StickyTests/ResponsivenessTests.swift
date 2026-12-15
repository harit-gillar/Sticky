import XCTest
import Combine
import SwiftUI
@testable import Sticky

/// Changing one sticky should only wake that sticky's window, and only the
/// changes the screen shows should wake anything at all.
@MainActor
final class ResponsivenessTests: XCTestCase {
    private var bag: Set<AnyCancellable> = []

    override func tearDown() {
        bag.removeAll()
        super.tearDown()
    }

    private func makeStore(notes: Int) throws -> (StickyStore, [UUID]) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("StickyResp-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let store = StickyStore(directory: dir)
        for note in store.stickies { store.deleteSticky(id: note.id) }
        let ids = (0..<notes).map { i -> UUID in
            var note = store.createSticky()
            note.title = "Note \(i)"
            note.tasks = [TodoItem(title: "First"), TodoItem(title: "Second", sortOrder: 1)]
            store.updateSticky(note)
            return note.id
        }
        return (store, ids)
    }

    private func counter(_ publisher: ObservableObjectPublisher) -> () -> Int {
        var count = 0
        publisher.sink { count += 1 }.store(in: &bag)
        return { count }
    }

    func testTypingInOneStickyWakesOnlyThatSticky() throws {
        let (store, ids) = try makeStore(notes: 3)
        let a = counter(store.observer(for: ids[0]).objectWillChange)
        let b = counter(store.observer(for: ids[1]).objectWillChange)
        let whole = counter(store.objectWillChange)

        let binding = store.binding(for: ids[0])
        for letter in "hello" { binding.wrappedValue.tasks[0].title.append(letter) }

        XCTAssertEqual(a(), 5)
        XCTAssertEqual(b(), 0, "another sticky's window was woken")
        XCTAssertEqual(whole(), 0, "every window was woken")
        XCTAssertEqual(store.sticky(for: ids[0])?.tasks[0].title, "Firsthello")
    }

    func testMovingAWindowWakesNothingButIsSaved() throws {
        let (store, ids) = try makeStore(notes: 2)
        let a = counter(store.observer(for: ids[0]).objectWillChange)
        let whole = counter(store.objectWillChange)

        store.updateWindowFrame(for: ids[0], frame: CGRect(x: 10, y: 20, width: 300, height: 400))

        XCTAssertEqual(a(), 0)
        XCTAssertEqual(whole(), 0)
        XCTAssertEqual(store.sticky(for: ids[0])?.windowFrame?.cgRect, CGRect(x: 10, y: 20, width: 300, height: 400))
        store.saveToDisk()
        let saved = StickyStore(directory: store.fileURL.deletingLastPathComponent())
        XCTAssertEqual(saved.sticky(for: ids[0])?.windowFrame?.cgRect, CGRect(x: 10, y: 20, width: 300, height: 400))
    }

    func testAddingOrRemovingAStickyWakesTheWindows() throws {
        let (store, ids) = try makeStore(notes: 2)
        let whole = counter(store.objectWillChange)
        let gone = counter(store.observer(for: ids[1]).objectWillChange)

        let added = store.createSticky()
        XCTAssertEqual(whole(), 1)
        XCTAssertEqual(store.menu.items.last?.id, added.id, "a new sticky shows in the menu at once")

        store.deleteSticky(id: ids[1])
        XCTAssertEqual(whole(), 2)
        XCTAssertEqual(gone(), 1, "the deleted sticky's window hears about it")
        XCTAssertFalse(store.menu.items.contains { $0.id == ids[1] })
    }

    func testTheMenuIgnoresTaskTextAndWaitsOutTitleTyping() throws {
        let (store, ids) = try makeStore(notes: 2)
        // Let the menu catch up with the setup's own renames first
        RunLoop.main.run(until: Date().addingTimeInterval(0.45))
        let menuChanges = counter(store.menu.objectWillChange)
        let binding = store.binding(for: ids[0])

        // Task text isn't in the menu
        binding.wrappedValue.tasks[0].title = "Changed"
        RunLoop.main.run(until: Date().addingTimeInterval(0.45))
        XCTAssertEqual(menuChanges(), 0)

        // A title typed letter by letter lands once, after a pause
        for letter in "abc" { binding.wrappedValue.title.append(letter) }
        XCTAssertEqual(menuChanges(), 0)
        RunLoop.main.run(until: Date().addingTimeInterval(0.45))
        XCTAssertEqual(menuChanges(), 1)
        XCTAssertEqual(store.menu.items.first?.title, "Note 0abc")

        // Ticking changes the count shown
        binding.wrappedValue.toggleTask(id: binding.wrappedValue.tasks[0].id)
        RunLoop.main.run(until: Date().addingTimeInterval(0.45))
        XCTAssertEqual(store.menu.items.first?.remaining, 1)
    }

    func testARowRedrawsOnlyWhenWhatItShowsChanges() {
        let task = TodoItem(title: "Buy milk")
        func row(_ task: TodoItem, theme: StickyColorTheme = .preset(.yellow), focus: Bool = false) -> TodoRowView {
            TodoRowView(task: task, colorTheme: theme, colorScheme: .light, isFocusTarget: focus,
                        onTextChange: { _ in }, onToggle: {}, onDelete: {}, onSubmit: {}, onCmdEnter: {},
                        onBackspaceEmpty: {}, onMoveUp: {}, onMoveDown: {}, onFocusGranted: {})
        }
        XCTAssertEqual(row(task), row(task), "new closures alone shouldn't redraw a row")
        var edited = task; edited.title = "Buy oat milk"
        XCTAssertNotEqual(row(task), row(edited))
        var ticked = task; ticked.isCompleted = true
        XCTAssertNotEqual(row(task), row(ticked))
        XCTAssertNotEqual(row(task), row(task, theme: .preset(.yellow, set: .earth)))
        XCTAssertNotEqual(row(task), row(task, focus: true))
    }

    func testEachSoundKeepsItsOwnPlayer() throws {
        // Up to 1.4.1 a note with its own sound replaced the shared player,
        // so the next sticky on Default played the wrong sound.
        let yay = try XCTUnwrap(Bundle.main.url(forResource: "Yay", withExtension: "mp3"))
        let confetti = try XCTUnwrap(Bundle.main.url(forResource: "confetti", withExtension: "mp3"))
        let players = SoundPlayers()
        players.play(confetti, volume: 0)
        players.play(yay, volume: 0)
        players.play(confetti, volume: 0)
        XCTAssertEqual(players.preparedFiles, [yay, confetti])
    }

    func testPlayingASoundDoesNotHoldUpTheMainThread() throws {
        let rizz = try XCTUnwrap(Bundle.main.url(forResource: "Rizz", withExtension: "mp3"))
        let players = SoundPlayers()
        let start = CACurrentMediaTime()
        players.play(rizz, volume: 0)
        let elapsed = CACurrentMediaTime() - start
        XCTAssertLessThan(elapsed, 0.005, "loading and starting the sound should happen off the main thread")
        _ = players.preparedFiles
    }
}
