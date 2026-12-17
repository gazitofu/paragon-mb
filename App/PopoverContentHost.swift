import AppKit

@MainActor
final class PopoverContentHost {
    private let popover: NSPopover
    private let contentSize: NSSize
    private let makeContent: @MainActor () -> NSViewController
    private let isPopoverShown: @MainActor () -> Bool
    private var closeObservation: CloseObservation?

    init(popover: NSPopover,
         contentSize: NSSize,
         makeContent: @escaping @MainActor () -> NSViewController,
         onDidClose: @escaping @MainActor () -> Void,
         isPopoverShown: (@MainActor () -> Bool)? = nil) {
        self.popover = popover
        self.contentSize = contentSize
        self.makeContent = makeContent
        self.isPopoverShown = isPopoverShown ?? { popover.isShown }

        let token = NotificationCenter.default.addObserver(
            forName: NSPopover.didCloseNotification, object: popover, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                // 닫힘 애니메이션 중 재열렸으면 분리만 생략해 보이는 패널을 유지한다.
                // 닫힘 알림마다 훅을 한 번 호출한다.
                if !self.isPopoverShown() {
                    self.detach()
                }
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
