// Original button: Riley Testut, 2019; native configuration: zLoader.
import UIKit

final class Button: UIButton {
    override func awakeFromNib() {
        super.awakeFromNib()
        var style = UIButton.Configuration.filled()
        style.title = currentTitle
        style.image = currentImage
        style.buttonSize = .large
        configuration = style
        titleLabel?.adjustsFontForContentSizeCategory = true
        titleLabel?.numberOfLines = 0
        backgroundColor = .clear
    }
}
