import SwiftUI
import UIKit

struct PagedTabView: UIViewControllerRepresentable {
    @Binding var selection: AppTab
    let tabs: [AppTab]
    let content: (AppTab) -> AnyView

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let controller = UIPageViewController(
            transitionStyle: .scroll,
            navigationOrientation: .horizontal,
            options: nil
        )

        context.coordinator.pageViewController = controller
        context.coordinator.controllers = tabs.reduce(into: [:]) { result, tab in
            let host = UIHostingController(rootView: content(tab))
            host.view.backgroundColor = .clear
            result[tab] = host
        }

        controller.dataSource = context.coordinator
        controller.delegate = context.coordinator

        if let current = context.coordinator.controllers[selection] {
            controller.setViewControllers([current], direction: .forward, animated: false)
        }

        context.coordinator.configureGesturesAndPaging(for: controller)
        return controller
    }

    func updateUIViewController(_ uiViewController: UIPageViewController, context: Context) {
        context.coordinator.parent = self
        context.coordinator.configureGesturesAndPaging(for: uiViewController)

        for tab in tabs {
            if let host = context.coordinator.controllers[tab] {
                host.rootView = content(tab)
            }
        }

        guard !context.coordinator.isProgrammatic,
              !context.coordinator.isUserTransitioning,
              uiViewController.transitionCoordinator == nil else { return }

        guard let current = uiViewController.viewControllers?.first,
              let currentTab = context.coordinator.tab(for: current),
              currentTab != selection,
              let target = context.coordinator.controllers[selection] else { return }

        let direction: UIPageViewController.NavigationDirection = {
            let currentIndex = tabs.firstIndex(of: currentTab) ?? 0
            let targetIndex = tabs.firstIndex(of: selection) ?? 0
            return targetIndex >= currentIndex ? .forward : .reverse
        }()

        context.coordinator.isProgrammatic = true
        uiViewController.setViewControllers([target], direction: direction, animated: true) { _ in
            context.coordinator.isProgrammatic = false
        }
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: PagedTabView
        var controllers: [AppTab: UIHostingController<AnyView>] = [:]
        weak var pageViewController: UIPageViewController?
        weak var leftEdgePan: UIScreenEdgePanGestureRecognizer?
        weak var rightEdgePan: UIScreenEdgePanGestureRecognizer?

        var isProgrammatic = false
        var isUserTransitioning = false

        init(_ parent: PagedTabView) {
            self.parent = parent
        }

        func configureGesturesAndPaging(for controller: UIPageViewController) {
            if let scrollView = controller.view.subviews.first(where: { $0 is UIScrollView }) as? UIScrollView {
                // Keep native animation but avoid gesture conflicts with row swipe actions.
                scrollView.isScrollEnabled = false
                scrollView.bounces = false
            }

            if leftEdgePan == nil {
                let left = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(handleEdgePan(_:)))
                left.edges = .left
                left.delegate = self
                left.cancelsTouchesInView = false
                controller.view.addGestureRecognizer(left)
                leftEdgePan = left
            }

            if rightEdgePan == nil {
                let right = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(handleEdgePan(_:)))
                right.edges = .right
                right.delegate = self
                right.cancelsTouchesInView = false
                controller.view.addGestureRecognizer(right)
                rightEdgePan = right
            }
        }

        @objc private func handleEdgePan(_ gesture: UIScreenEdgePanGestureRecognizer) {
            guard gesture.state == .ended,
                  let view = pageViewController?.view else { return }

            let translation = gesture.translation(in: view).x
            let threshold: CGFloat = 28
            guard abs(translation) > threshold else { return }

            if gesture.edges.contains(.left), translation > 0 {
                moveSelection(by: -1)
            } else if gesture.edges.contains(.right), translation < 0 {
                moveSelection(by: 1)
            }
        }

        private func moveSelection(by step: Int) {
            guard !isProgrammatic, !isUserTransitioning,
                  let currentIndex = parent.tabs.firstIndex(of: parent.selection) else { return }

            let targetIndex = currentIndex + step
            guard parent.tabs.indices.contains(targetIndex) else { return }
            parent.selection = parent.tabs[targetIndex]
        }

        func tab(for controller: UIViewController) -> AppTab? {
            controllers.first { $0.value === controller }?.key
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerBefore viewController: UIViewController
        ) -> UIViewController? {
            guard let currentTab = tab(for: viewController),
                  let index = parent.tabs.firstIndex(of: currentTab),
                  index > 0 else { return nil }
            return controllers[parent.tabs[index - 1]]
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerAfter viewController: UIViewController
        ) -> UIViewController? {
            guard let currentTab = tab(for: viewController),
                  let index = parent.tabs.firstIndex(of: currentTab),
                  index < parent.tabs.count - 1 else { return nil }
            return controllers[parent.tabs[index + 1]]
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            willTransitionTo pendingViewControllers: [UIViewController]
        ) {
            isUserTransitioning = true
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            didFinishAnimating finished: Bool,
            previousViewControllers: [UIViewController],
            transitionCompleted completed: Bool
        ) {
            isUserTransitioning = false
            guard completed,
                  !isProgrammatic,
                  let current = pageViewController.viewControllers?.first,
                  let tab = tab(for: current) else { return }
            parent.selection = tab
        }
    }
}

extension PagedTabView.Coordinator: UIGestureRecognizerDelegate {
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let edgePan = gestureRecognizer as? UIScreenEdgePanGestureRecognizer,
              let view = pageViewController?.view else { return true }

        let velocity = edgePan.velocity(in: view)
        return abs(velocity.x) > abs(velocity.y)
    }
}
