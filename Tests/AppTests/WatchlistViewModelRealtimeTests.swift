import AppKit
import SwiftUI
import XCTest
import PMCore
@testable import PARAGON_MB

@MainActor
final class WatchlistViewModelRealtimeTests: XCTestCase {
    private let sampleSymbols = [
        Symbol(code: "005930", name: "삼성전자"),
        Symbol(code: "000660", name: "SK하이닉스"),
    ]
    private let sampleQuote = Quote(price: 70_000, previousClose: 69_650)

    func testAC10_realtimeGaveUp_marksDisconnected() async throws {
        let (viewModel, service) = try await startNormal()

        await deliverGaveUp(to: viewModel, through: service)

        XCTAssertEqual(viewModel.state, .wsDisconnected)
        XCTAssertTrue(viewModel.realtimeGaveUp)
    }

    func testAC10_connectionAfterGaveUp_restoresNormalState() async throws {
        let (viewModel, service) = try await startNormal()
        await deliverGaveUp(to: viewModel, through: service)
        XCTAssertTrue(viewModel.realtimeGaveUp)
        XCTAssertEqual(viewModel.state, .wsDisconnected)

        service.emit(.connection(true))
        let recovered = await drainTasks { viewModel.state == .normal && !viewModel.realtimeGaveUp }

        XCTAssertTrue(recovered, "재구독 성공 뒤 정상 상태로 복구되어야 합니다")
        XCTAssertFalse(viewModel.realtimeGaveUp)
        XCTAssertEqual(viewModel.state, .normal)
    }

    func testAC10_refreshAfterGaveUp_clearsFlagAndRestartsService() async throws {
        let (viewModel, service) = try await startNormal()
        await deliverGaveUp(to: viewModel, through: service)
        XCTAssertTrue(viewModel.realtimeGaveUp)
        let before = await service.startCallCount

        viewModel.refresh()
        let restarted = await drainTasks { await service.startCallCount >= before + 1 }

        XCTAssertTrue(restarted, "새로고침으로 서비스가 다시 시작되어야 합니다")
        XCTAssertFalse(viewModel.realtimeGaveUp)
        XCTAssertTrue(viewModel.isRefreshing)
        let after = await service.startCallCount
        XCTAssertEqual(after - before, 1)
    }

    func testAC10_gaveUpDuringRefresh_clearsRefreshing() async throws {
        let (viewModel, service) = try await startNormal()
        viewModel.refresh()
        XCTAssertTrue(viewModel.isRefreshing)

        await deliverGaveUp(to: viewModel, through: service)

        XCTAssertTrue(viewModel.realtimeGaveUp)
        XCTAssertFalse(viewModel.isRefreshing)
    }

    func testAC10b_gaveUpWhileLoading_restoresDisconnectedState() async throws {
        let (viewModel, service) = try await startNormal()
        service.emit(.connection(false))
        let disconnected = await drainTasks { viewModel.state == .wsDisconnected }
        XCTAssertTrue(disconnected, "정상 상태에서 끊김 상태로 전환되어야 합니다")
        await deliverGaveUp(to: viewModel, through: service)
        XCTAssertEqual(viewModel.state, .wsDisconnected)

        viewModel.refresh()
        XCTAssertEqual(viewModel.state, .loading)
        XCTAssertTrue(viewModel.isRefreshing)
        XCTAssertFalse(viewModel.realtimeGaveUp)

        await deliverGaveUp(to: viewModel, through: service)
        XCTAssertEqual(viewModel.state, .wsDisconnected)
        XCTAssertTrue(viewModel.realtimeGaveUp)
        XCTAssertFalse(viewModel.isRefreshing)
    }

    func testAC10c_loadFailureThenGaveUp_duringRefreshShowsNetworkError() async throws {
        let (viewModel, service) = try await startNormal()
        service.emit(.connection(false))
        let disconnected = await drainTasks { viewModel.state == .wsDisconnected }
        XCTAssertTrue(disconnected, "정상 상태에서 끊김 상태로 전환되어야 합니다")

        viewModel.refresh()
        XCTAssertEqual(viewModel.state, .loading)
        XCTAssertFalse(viewModel.loadFailed)
        XCTAssertTrue(viewModel.isRefreshing)

        service.emit(.error(.loadFailed))
        let loadFailed = await drainTasks { viewModel.loadFailed }
        XCTAssertTrue(loadFailed, "재연결 정지 전에 조회 실패가 반영되어야 합니다")
        await deliverGaveUp(to: viewModel, through: service)

        XCTAssertEqual(viewModel.state, .wsDisconnected)
        XCTAssertTrue(viewModel.realtimeGaveUp)
        XCTAssertTrue(viewModel.loadFailed)
        XCTAssertFalse(viewModel.isRefreshing)
        XCTAssertEqual(MarketStatusHeader.bannerKind(state: viewModel.state, loadFailed: viewModel.loadFailed,
                                                     realtimeGaveUp: viewModel.realtimeGaveUp), .networkError)
    }

    func testAC10c_bannerKind_matchesAllTwentyInputs() {
        let rows: [(WatchlistViewModel.ScreenState, Bool, Bool, AlertBanner.Kind?)] = [
            (.empty, false, false, nil),
            (.empty, false, true, nil),
            (.empty, true, false, .networkError),
            (.empty, true, true, .networkError),
            (.loading, false, false, nil),
            (.loading, false, true, nil),
            (.loading, true, false, .networkError),
            (.loading, true, true, .networkError),
            (.normal, false, false, nil),
            (.normal, false, true, nil),
            (.normal, true, false, .networkError),
            (.normal, true, true, .networkError),
            (.wsDisconnected, false, false, .wsDisconnected),
            (.wsDisconnected, false, true, .wsGaveUp),
            (.wsDisconnected, true, false, .networkError),
            (.wsDisconnected, true, true, .networkError),
            (.authFailed, false, false, .authFailed),
            (.authFailed, false, true, .authFailed),
            (.authFailed, true, false, .authFailed),
            (.authFailed, true, true, .authFailed),
        ]

        for (state, loadFailed, realtimeGaveUp, expected) in rows {
            XCTAssertEqual(MarketStatusHeader.bannerKind(state: state, loadFailed: loadFailed,
                                                         realtimeGaveUp: realtimeGaveUp), expected,
                           "화면 상태 \(state), 조회 실패 \(loadFailed), 재연결 정지 \(realtimeGaveUp)의 배너가 다릅니다")
        }
    }

    func testAC10_bannerSnapshots_writeBothPNGs() async throws {
        let (stopped, stoppedService) = try await startNormal()
        await deliverGaveUp(to: stopped, through: stoppedService)
        try writeBanner(stopped, gaveUp: true, filename: "ws-gaveup-banner.png")

        let (reconnecting, reconnectingService) = try await startNormal()
        reconnectingService.emit(.connection(false))
        let disconnected = await drainTasks { reconnecting.state == .wsDisconnected }
        XCTAssertTrue(disconnected, "재연결 중 상태가 표시되어야 합니다")
        try writeBanner(reconnecting, gaveUp: false, filename: "ws-reconnecting-banner.png")
    }

    private func startNormal() async throws -> (WatchlistViewModel, MockQuoteService) {
        let store = try makeStore(symbols: sampleSymbols)
        let service = MockQuoteService()
        let sample = sampleSymbols[0]
        let viewModel = WatchlistViewModel(store: store, service: service,
                                           reachability: MockNetworkReachability(), symbolLookup: { _ in sample })
        viewModel.start()
        let started = await drainTasks { await service.startCallCount == 1 }
        XCTAssertTrue(started, "초기 서비스 시작이 필요합니다")
        service.emit(.quote(code: sample.code, quote: sampleQuote))
        let ready = await drainTasks { viewModel.state == .normal && viewModel.quotes[sample.code] == self.sampleQuote }
        XCTAssertTrue(ready, "시세를 적용한 정상 상태가 필요합니다")
        return (viewModel, service)
    }

    private func deliverGaveUp(to viewModel: WatchlistViewModel, through service: MockQuoteService) async {
        service.emit(.error(.realtimeGaveUp))
        let received = await drainTasks { viewModel.realtimeGaveUp }
        XCTAssertTrue(received, "재연결 정지 이벤트가 화면 상태에 반영되어야 합니다")
    }

    private func makeStore(symbols: [Symbol]) throws -> WatchlistStore {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("test-watchlist-\(UUID().uuidString).json")
        let store = WatchlistStore(fileURL: url)
        try store.save(symbols)
        addTeardownBlock { try FileManager.default.removeItem(at: url) }
        return store
    }

    private func drainTasks(until condition: () async -> Bool) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now + .seconds(1)
        while !(await condition()) {
            guard clock.now < deadline else { return false }
            for _ in 0..<20 { await Task.yield() }
            do {
                try await Task.sleep(for: .milliseconds(5))
            } catch {
                return false
            }
        }
        return true
    }

    private func writeBanner(_ viewModel: WatchlistViewModel, gaveUp: Bool, filename: String) throws {
        guard viewModel.state == .wsDisconnected, viewModel.realtimeGaveUp == gaveUp else {
            XCTFail("촬영 전 배너 상태가 예상과 다릅니다 \(filename)")
            return
        }

        let renderer = ImageRenderer(content: MarketStatusHeader(viewModel: viewModel).frame(width: 320))
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.cgImage, "배너 이미지를 그리지 못했습니다")
        let bitmap = NSBitmapImageRep(cgImage: image)
        let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]), "배너를 PNG로 인코딩하지 못했습니다")

        guard viewModel.state == .wsDisconnected, viewModel.realtimeGaveUp == gaveUp else {
            XCTFail("촬영 후 배너 상태가 바뀌었습니다 \(filename)")
            return
        }

        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("paragon-qa", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let destination = directory.appendingPathComponent(filename)
        try png.write(to: destination, options: .atomic)
        XCTAssertTrue(FileManager.default.fileExists(atPath: destination.path), "배너 PNG가 생성되어야 합니다")
        print("배너 스냅숏 \(destination.path)")
    }
}
