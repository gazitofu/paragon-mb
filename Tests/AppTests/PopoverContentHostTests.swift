import AppKit
import XCTest
import PMCore
@testable import PARAGON_MB

@MainActor
final class PopoverContentHostTests: XCTestCase {
    func test01_initDoesNotCreateContent() {
        let popover = NSPopover()
        var makeCount = 0
        let host = makeHost(popover: popover, onMakeContent: { makeCount += 1 })

        XCTAssertFalse(host.hasContent, "생성 직후에는 콘텐츠가 없어야 합니다")
        XCTAssertEqual(makeCount, 0, "생성 직후에는 콘텐츠 팩토리가 호출되면 안 됩니다")
    }

    func test02_attachAppliesSizeAndKeepsAttachedInstance() throws {
        let popover = NSPopover()
        var makeCount = 0
        let host = makeHost(popover: popover, onMakeContent: { makeCount += 1 })

        host.attach()

        XCTAssertTrue(host.hasContent, "부착 뒤에는 콘텐츠가 있어야 합니다")
        XCTAssertEqual(makeCount, 1, "첫 부착에서 콘텐츠를 한 번 만들어야 합니다")
        XCTAssertEqual(popover.contentSize, NSSize(width: 320, height: 360), "팝오버 크기가 320×360이어야 합니다")
        let firstContent = try XCTUnwrap(popover.contentViewController, "첫 부착의 컨트롤러가 필요합니다")

        host.attach()

        XCTAssertEqual(makeCount, 1, "이미 부착된 상태에서는 콘텐츠를 다시 만들면 안 됩니다")
        XCTAssertTrue(popover.contentViewController === firstContent, "이미 부착된 컨트롤러를 유지해야 합니다")
    }

    func test03_ownDidCloseDetachesBeforeCallingHookOnce() {
        let popover = NSPopover()
        var closeCount = 0
        var hasContentAtCloseHook: Bool?
        let host = makeHost(popover: popover, onDidClose: {
            closeCount += 1
            hasContentAtCloseHook = popover.contentViewController != nil
        })
        host.attach()

        postDidClose(for: popover)

        XCTAssertFalse(host.hasContent, "자기 팝오버가 닫히면 콘텐츠를 분리해야 합니다")
        XCTAssertEqual(closeCount, 1, "자기 팝오버 닫힘 훅은 한 번만 호출되어야 합니다")
        XCTAssertEqual(hasContentAtCloseHook, false, "닫힘 훅에 진입하기 전에 콘텐츠를 분리해야 합니다")
    }

    func test04_ignoresAnotherPopoversDidClose() throws {
        let popover = NSPopover()
        let otherPopover = NSPopover()
        var closeCount = 0
        let host = makeHost(popover: popover, onDidClose: { closeCount += 1 })
        host.attach()
        let firstContent = try XCTUnwrap(popover.contentViewController, "닫힘 알림 전에 부착된 컨트롤러가 필요합니다")

        postDidClose(for: otherPopover)

        XCTAssertTrue(host.hasContent, "다른 팝오버의 닫힘 알림으로 내 콘텐츠가 분리되면 안 됩니다")
        XCTAssertTrue(popover.contentViewController === firstContent, "다른 팝오버의 닫힘 뒤에도 같은 컨트롤러를 유지해야 합니다")
        XCTAssertEqual(closeCount, 0, "다른 팝오버의 닫힘으로 훅이 호출되면 안 됩니다")
    }

    func test05_attachAfterDidCloseCreatesNewContent() throws {
        let popover = NSPopover()
        var makeCount = 0
        let host = makeHost(popover: popover, onMakeContent: { makeCount += 1 })
        host.attach()
        let firstContent = try XCTUnwrap(popover.contentViewController, "첫 부착의 컨트롤러가 필요합니다")

        postDidClose(for: popover)
        host.attach()

        XCTAssertEqual(makeCount, 2, "닫힘 뒤 다시 부착하면 콘텐츠를 새로 만들어야 합니다")
        let secondContent = try XCTUnwrap(popover.contentViewController, "재부착의 컨트롤러가 필요합니다")
        XCTAssertTrue(secondContent !== firstContent, "재부착은 새로운 컨트롤러를 사용해야 합니다")
    }

    func test06_didCloseDismissesUndoToast() throws {
        let symbol = Symbol(code: "005930", name: "삼성전자")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("test-watchlist-\(UUID().uuidString).json")
        let store = WatchlistStore(fileURL: url)
        try store.save([symbol])
        addTeardownBlock { try FileManager.default.removeItem(at: url) }
        let viewModel = WatchlistViewModel(store: store, service: MockQuoteService(),
                                           reachability: MockNetworkReachability(), symbolLookup: { _ in symbol })
        let popover = NSPopover()
        let host = makeHost(popover: popover, onDidClose: { viewModel.dismissUndoToast() })
        host.attach()
        viewModel.start()
        viewModel.remove(symbol)
        XCTAssertNotNil(viewModel.undoToast, "종목 삭제로 되돌리기 토스트가 표시되어야 합니다")

        withExtendedLifetime(host) {
            postDidClose(for: popover)
        }

        XCTAssertNil(viewModel.undoToast, "팝오버가 닫히면 되돌리기 토스트를 해제해야 합니다")
    }

    func test07_releasedHostDoesNotCallCloseHook() {
        let popover = NSPopover()
        var closeCount = 0
        weak var releasedHost: PopoverContentHost?

        autoreleasepool {
            var host: PopoverContentHost? = makeHost(popover: popover, onDidClose: { closeCount += 1 })
            releasedHost = host
            host?.attach()
            host = nil
        }

        XCTAssertNil(releasedHost, "호스트가 해제되어야 합니다")
        postDidClose(for: popover)
        XCTAssertEqual(closeCount, 0, "호스트 해제 뒤에는 닫힘 훅이 호출되면 안 됩니다")
    }

    func test08_reopenedPopoverKeepsContentAndCallsCloseHookOnce() throws {
        let popover = NSPopover()
        var closeCount = 0
        let host = makeHost(popover: popover, onDidClose: { closeCount += 1 }, isPopoverShown: { true })
        host.attach()
        let firstContent = try XCTUnwrap(popover.contentViewController, "닫힘 알림 전에 부착된 컨트롤러가 필요합니다")

        withExtendedLifetime(host) {
            postDidClose(for: popover)
        }

        XCTAssertTrue(popover.contentViewController === firstContent, "재열림 중에는 같은 컨트롤러를 유지해야 합니다")
        XCTAssertEqual(closeCount, 1, "재열림 중에도 닫힘 훅을 한 번 호출해야 합니다")
    }

    func test09_reopenedPopoverReusesContentAndDetachesOnNextClose() {
        let popover = NSPopover()
        var isShown = true
        var makeCount = 0
        var closeCount = 0
        let host = makeHost(popover: popover, onMakeContent: { makeCount += 1 },
                            onDidClose: { closeCount += 1 }, isPopoverShown: { isShown })
        host.attach()
        postDidClose(for: popover)

        let makeCountBeforeReattach = makeCount
        host.attach()

        XCTAssertEqual(makeCount, makeCountBeforeReattach, "재열림으로 다시 부착할 때 기존 콘텐츠를 재사용해야 합니다")

        isShown = false
        withExtendedLifetime(host) {
            postDidClose(for: popover)
        }

        XCTAssertNil(popover.contentViewController, "다음 닫힘에서 팝오버가 보이지 않으면 콘텐츠를 분리해야 합니다")
        XCTAssertEqual(closeCount, 2, "두 닫힘 알림에서 훅을 한 번씩 호출해야 합니다")
    }

    func test10_didCloseWhileReopenedDismissesUndoToastAndKeepsContent() throws {
        let symbol = Symbol(code: "005930", name: "삼성전자")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("test-watchlist-\(UUID().uuidString).json")
        let store = WatchlistStore(fileURL: url)
        try store.save([symbol])
        addTeardownBlock { try FileManager.default.removeItem(at: url) }
        let viewModel = WatchlistViewModel(store: store, service: MockQuoteService(),
                                           reachability: MockNetworkReachability(), symbolLookup: { _ in symbol })
        let popover = NSPopover()
        let host = makeHost(popover: popover, onDidClose: { viewModel.dismissUndoToast() }, isPopoverShown: { true })
        host.attach()
        let firstContent = try XCTUnwrap(popover.contentViewController, "닫힘 알림 전에 부착된 컨트롤러가 필요합니다")
        viewModel.start()
        viewModel.remove(symbol)
        XCTAssertNotNil(viewModel.undoToast, "종목 삭제로 되돌리기 토스트가 표시되어야 합니다")

        withExtendedLifetime(host) {
            postDidClose(for: popover)
        }

        XCTAssertNil(viewModel.undoToast, "재열림 중에도 되돌리기 토스트를 해제해야 합니다")
        XCTAssertTrue(popover.contentViewController === firstContent, "토스트 해제 뒤에도 같은 컨트롤러를 유지해야 합니다")
    }

    private func makeHost(popover: NSPopover,
                          onMakeContent: @escaping @MainActor () -> Void = {},
                          onDidClose: @escaping @MainActor () -> Void = {},
                          isPopoverShown: (@MainActor () -> Bool)? = nil) -> PopoverContentHost {
        PopoverContentHost(popover: popover, contentSize: NSSize(width: 320, height: 360), makeContent: {
            onMakeContent()
            let controller = NSViewController()
            controller.view = NSView(frame: .zero)
            return controller
        }, onDidClose: onDidClose, isPopoverShown: isPopoverShown)
    }

    private func postDidClose(for popover: NSPopover) {
        NotificationCenter.default.post(name: NSPopover.didCloseNotification, object: popover)
    }
}
