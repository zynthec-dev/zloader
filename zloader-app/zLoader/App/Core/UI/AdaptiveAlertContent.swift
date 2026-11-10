import UIKit

/// Keep legacy alert content scrollable instead of fixing its height to the
/// default font size. The enclosing UIAlertController retains its native actions.
@MainActor extension UIViewController {
    func useAdaptiveAlertContent(preferredWidth: CGFloat) {
        guard let content = view, !(content is UIScrollView) else { return }
        func updateText(in view: UIView) {
            if let label = view as? UILabel {
                label.font = .preferredFont(forTextStyle: .body)
                label.adjustsFontForContentSizeCategory = true
                label.numberOfLines = 0
            }
            if let field = view as? UITextField {
                field.font = .preferredFont(forTextStyle: .body)
                field.adjustsFontForContentSizeCategory = true
            }
            if view is UILabel || view is UITextField {
                for constraint in view.constraints where constraint.firstAttribute == .height && constraint.secondItem == nil {
                    constraint.isActive = false
                }
            }
            // UIButton configures its own title and symbol sizing.
            if !(view is UIButton) { view.subviews.forEach { updateText(in: $0) } }
        }
        updateText(in: content)
        for stack in content.subviews.compactMap({ $0 as? UIStackView }) {
            NSLayoutConstraint.activate([
                stack.leadingAnchor.constraint(equalTo: content.layoutMarginsGuide.leadingAnchor),
                stack.trailingAnchor.constraint(equalTo: content.layoutMarginsGuide.trailingAnchor)
            ])
        }
        // Text fields may already carry a default-height constraint.
        for constraint in content.constraints where constraint.firstAttribute == .height && constraint.secondItem == nil {
            constraint.isActive = false
        }
        let scroll = AdaptiveAlertScrollView(content: content, width: preferredWidth)
        view = scroll
        scroll.onSize = { [weak self] size in
            guard let self, abs(self.preferredContentSize.height - size.height) > 0.5 || self.preferredContentSize.width != size.width else { return }
            self.preferredContentSize = size
        }
        scroll.measure()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (controller: UIViewController, _: UITraitCollection) in
            controller.view.setNeedsLayout()
        }
    }
}

private final class AdaptiveAlertScrollView: UIScrollView {
    private let content: UIView
    private let preferredWidth: CGFloat
    private let initialHeight: CGFloat
    var onSize: ((CGSize) -> Void)?

    init(content: UIView, width: CGFloat) {
        self.content = content
        preferredWidth = width
        initialHeight = max(44, content.bounds.height)
        super.init(frame: CGRect(x: 0, y: 0, width: width, height: 1))
        backgroundColor = content.backgroundColor
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor),
            content.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor),
            content.bottomAnchor.constraint(equalTo: contentLayoutGuide.bottomAnchor),
            content.widthAnchor.constraint(equalTo: frameLayoutGuide.widthAnchor)
        ])
        keyboardDismissMode = .interactive
    }
    required init?(coder: NSCoder) { fatalError("Use init(content:width:)") }

    override func layoutSubviews() {
        super.layoutSubviews()
        measure()
    }

    func measure() {
        let width = bounds.width > 0 ? bounds.width : preferredWidth
        let size = content.systemLayoutSizeFitting(CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
        let availableHeight = window?.bounds.height ?? initialHeight
        onSize?(CGSize(width: width, height: min(max(44, size.height), availableHeight / 2)))
    }
}
