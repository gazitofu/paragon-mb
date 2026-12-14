import AppKit

@MainActor
final class PopoverContentHost {
    private let popover: NSPopover
    private let contentSize: NSSize
    private let makeContent: @MainActor () -> NSViewController
    private var closeObservation: CloseObservation?

    init(popover: NSPopover,
         contentSize: NSSize,
         makeContent: @escaping @MainActor () -> NSViewController,
         onDidClose: @escaping @MainActor () -> Void) {
        self.popover = popover
        self.contentSize = contentSize
        self.makeContent = makeContent

        let token = NotificationCenter.default.addObserver(
            forName: NSPopover.didCloseNotification, object: popover, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                // 닫힘 애니메이션 중 다시 열린 경우(빠른 연타) 늦게 온 didClose가 보이는 패널을 떼지 않는다.
                guard !self.popover.isShown else { return }
                self.detach()
                onDidClose()
            }
        }
        closeObservation = CloseObservation(token: token)
    }

    var hasContent: Bool { popover.contentViewController != nil }

    func attach() {
        guard !hasContent else { return }
        popover.contentViewController = makeContent()
        popover.contentSize = contentSize
    }

    func detach() {
        popover.contentViewController = nil
    }

    private final class CloseObservation {
        private let token: NSObjectProtocol

        init(token: NSObjectProtocol) {
            self.token = token
        }

        deinit {
            NotificationCenter.default.removeObserver(token)
        }
    }
}
