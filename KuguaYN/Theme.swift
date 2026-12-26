import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255.0,
                  green: CGFloat((hex >> 8) & 0xFF) / 255.0,
                  blue: CGFloat(hex & 0xFF) / 255.0,
                  alpha: alpha)
    }
}

final class GradientBackgroundView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }
    var gradient: CAGradientLayer { layer as! CAGradientLayer }

    init(colors: [UIColor]) {
        super.init(frame: .zero)
        gradient.colors = colors.map { $0.cgColor }
        gradient.startPoint = CGPoint(x: 0.5, y: 0)
        gradient.endPoint = CGPoint(x: 0.5, y: 1)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

/// 仿 iOS 液态玻璃的视图：毛玻璃 + 渐变高光 + 白色描边 + 连续圆角。
final class GlassView: UIView {
    private let blurView: UIVisualEffectView
    private let gradientLayer = CAGradientLayer()
    private let cornerRadiusValue: CGFloat

    init(radius: CGFloat = 18,
         c1: UIColor = UIColor.white.withAlphaComponent(0.34),
         c2: UIColor = UIColor.white.withAlphaComponent(0.10),
         stroke: UIColor = UIColor.white.withAlphaComponent(0.55),
         blurStyle: UIBlurEffect.Style = .systemUltraThinMaterialLight,
         strokeWidth: CGFloat = 1.2) {
        cornerRadiusValue = radius
        blurView = UIVisualEffectView(effect: UIBlurEffect(style: blurStyle))
        super.init(frame: .zero)
        blurView.isUserInteractionEnabled = false
        addSubview(blurView)

        gradientLayer.colors = [c1.cgColor, c2.cgColor]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.addSublayer(gradientLayer)

        layer.borderWidth = strokeWidth
        layer.borderColor = stroke.cgColor
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
        clipsToBounds = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        blurView.frame = bounds
        blurView.layer.cornerRadius = cornerRadiusValue
        blurView.layer.cornerCurve = .continuous
        blurView.clipsToBounds = true
        gradientLayer.frame = bounds
        gradientLayer.cornerRadius = cornerRadiusValue
        gradientLayer.cornerCurve = .continuous
    }
}

/// 全局按压反馈：点按缩放 + 轻震动。
final class TapScaleButton: UIButton {
    var key: String = ""

    override init(frame: CGRect) {
        super.init(frame: frame)
        addTarget(self, action: #selector(onDown), for: .touchDown)
        addTarget(self, action: #selector(onUp),
                  for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func onDown() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        UIView.animate(withDuration: 0.08) {
            self.transform = CGAffineTransform(scaleX: 0.93, y: 0.93)
        }
    }

    @objc private func onUp() {
        UIView.animate(withDuration: 0.16, delay: 0, usingSpringWithDamping: 0.55,
                       initialSpringVelocity: 0.6, options: []) {
            self.transform = .identity
        }
    }
}

/// 液态玻璃按钮。
final class GlassButton: UIButton {
    init(title: String,
         fontSize: CGFloat = 16,
         bold: Bool = true,
         radius: CGFloat = 20,
         c1: UIColor = UIColor.white.withAlphaComponent(0.40),
         c2: UIColor = UIColor.white.withAlphaComponent(0.12),
         stroke: UIColor = UIColor.white.withAlphaComponent(0.70),
         titleColor: UIColor = UIColor(hex: 0x123A25),
         blurStyle: UIBlurEffect.Style = .systemUltraThinMaterialLight) {
        super.init(frame: .zero)
        setTitle(title, for: .normal)
        setTitleColor(titleColor, for: .normal)
        setTitleColor(titleColor.withAlphaComponent(0.5), for: .disabled)
        titleLabel?.font = bold ? UIFont.boldSystemFont(ofSize: fontSize) : UIFont.systemFont(ofSize: fontSize)
        titleLabel?.adjustsFontSizeToFitWidth = true
        titleLabel?.minimumScaleFactor = 0.75

        let bg = GlassView(radius: radius, c1: c1, c2: c2, stroke: stroke, blurStyle: blurStyle)
        bg.isUserInteractionEnabled = false
        bg.translatesAutoresizingMaskIntoConstraints = false
        insertSubview(bg, at: 0)
        NSLayoutConstraint.activate([
            bg.leadingAnchor.constraint(equalTo: leadingAnchor),
            bg.trailingAnchor.constraint(equalTo: trailingAnchor),
            bg.topAnchor.constraint(equalTo: topAnchor),
            bg.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        addTarget(self, action: #selector(onDown), for: [.touchDown, .touchDragEnter])
        addTarget(self, action: #selector(onUp),
                  for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func onDown() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        UIView.animate(withDuration: 0.08) {
            self.transform = CGAffineTransform(scaleX: 0.95, y: 0.95)
        }
    }

    @objc private func onUp() {
        UIView.animate(withDuration: 0.16, delay: 0, usingSpringWithDamping: 0.55,
                       initialSpringVelocity: 0.6, options: []) {
            self.transform = .identity
        }
    }
}

/// 液态玻璃输入框。
final class GlassTextField: UITextField {
    init(placeholder: String, secure: Bool = false) {
        super.init(frame: .zero)
        let bg = GlassView(radius: 14,
                           c1: UIColor.white.withAlphaComponent(0.50),
                           c2: UIColor.white.withAlphaComponent(0.27),
                           stroke: UIColor.white.withAlphaComponent(0.80))
        bg.isUserInteractionEnabled = false
        bg.translatesAutoresizingMaskIntoConstraints = false
        insertSubview(bg, at: 0)
        NSLayoutConstraint.activate([
            bg.leadingAnchor.constraint(equalTo: leadingAnchor),
            bg.trailingAnchor.constraint(equalTo: trailingAnchor),
            bg.topAnchor.constraint(equalTo: topAnchor),
            bg.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        borderStyle = .none
        backgroundColor = .clear
        textColor = UIColor(hex: 0x123A25)
        tintColor = UIColor(hex: 0x2E8B57)
        font = UIFont.systemFont(ofSize: 16)
        attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [.foregroundColor: UIColor(hex: 0x335A49).withAlphaComponent(0.55)]
        )
        isSecureTextEntry = secure
        autocapitalizationType = .none
        autocorrectionType = .no
        spellCheckingType = .no

        leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        leftViewMode = .always
        rightView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        rightViewMode = .always
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setRightAccessoryWidth(_ width: CGFloat) {
        rightView = UIView(frame: CGRect(x: 0, y: 0, width: width, height: 1))
        rightViewMode = .always
    }
}

final class ThinProgressView: UIView {
    private let fillView = UIView()
    private var ratio: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(hex: 0x1E3A2B)
        layer.cornerRadius = 4
        clipsToBounds = true
        fillView.layer.cornerRadius = 4
        addSubview(fillView)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setProgress(_ p: CGFloat, color: UIColor) {
        ratio = max(0, min(1, p))
        fillView.backgroundColor = color
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        fillView.frame = CGRect(x: 0, y: 0, width: bounds.width * ratio, height: bounds.height)
    }
}

/// 列表卡片（携带假条 id，用于点击切换勾选）。
final class LeaveCard: GlassView {
    var leaveId: String = ""
}

// MARK: - helpers

func makeLabel(_ text: String,
               size: CGFloat,
               weight: UIFont.Weight = .regular,
               color: UIColor = UIColor(hex: 0x153B26),
               lines: Int = 1) -> UILabel {
    let l = UILabel()
    l.text = text
    l.textColor = color
    l.font = UIFont.systemFont(ofSize: size, weight: weight)
    l.numberOfLines = lines
    return l
}

func makeGlassCard(_ content: UIView,
                   radius: CGFloat = 22,
                   pad: UIEdgeInsets = UIEdgeInsets(top: 18, left: 18, bottom: 18, right: 18)) -> GlassView {
    let card = GlassView(radius: radius)
    content.translatesAutoresizingMaskIntoConstraints = false
    card.addSubview(content)
    NSLayoutConstraint.activate([
        content.topAnchor.constraint(equalTo: card.topAnchor, constant: pad.top),
        content.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: pad.left),
        content.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -pad.right),
        content.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -pad.bottom)
    ])
    return card
}

// MARK: - logging

extension Notification.Name {
    static let kuguaLogChanged = Notification.Name("kugua.log.changed")
}

final class LogCenter {
    private static let lock = NSLock()
    private static var lines: [String] = []
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    static func add(_ s: String) {
        let line = "[" + formatter.string(from: Date()) + "] " + s
        lock.lock()
        lines.append(line)
        if lines.count > 300 { lines.removeFirst(lines.count - 300) }
        let snapshot = lines.joined(separator: "\n")
        lock.unlock()
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .kuguaLogChanged, object: snapshot)
        }
    }

    static var text: String {
        lock.lock()
        let t = lines.joined(separator: "\n")
        lock.unlock()
        return t
    }
}

// MARK: - toast

func showKuguaToast(_ text: String) {
    DispatchQueue.main.async {
        guard let window = UIApplication.shared.windows.first(where: { $0.isKeyWindow }) else { return }
        let box = UIView()
        box.backgroundColor = UIColor(white: 0, alpha: 0.72)
        box.layer.cornerRadius = 18
        box.translatesAutoresizingMaskIntoConstraints = false
        let label = UILabel()
        label.text = text
        label.textColor = .white
        label.font = UIFont.systemFont(ofSize: 13)
        label.textAlignment = .center
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: box.topAnchor, constant: 8),
            label.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -8),
            label.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 14),
            label.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -14)
        ])
        window.addSubview(box)
        NSLayoutConstraint.activate([
            box.centerXAnchor.constraint(equalTo: window.centerXAnchor),
            box.bottomAnchor.constraint(equalTo: window.safeAreaLayoutGuide.bottomAnchor, constant: -90),
            box.widthAnchor.constraint(lessThanOrEqualTo: window.widthAnchor, constant: -60)
        ])
        box.alpha = 0
        UIView.animate(withDuration: 0.2, animations: {
            box.alpha = 1
        }, completion: { _ in
            UIView.animate(withDuration: 0.3, delay: 1.5, options: [], animations: {
                box.alpha = 0
            }, completion: { _ in
                box.removeFromSuperview()
            })
        })
    }
}

// MARK: - json value conversion (mirrors org.json optString/optInt behaviour)

func str(_ v: Any?) -> String {
    guard let v = v, !(v is NSNull) else { return "" }
    if let n = v as? NSNumber {
        if CFGetTypeID(n) == CFBooleanGetTypeID() {
            return n.boolValue ? "true" : "false"
        }
        return n.stringValue
    }
    if let s = v as? String { return s }
    return "\(v)"
}

func intVal(_ v: Any?) -> Int {
    if let n = v as? NSNumber { return n.intValue }
    if let s = v as? String { return Int(s) ?? -1 }
    return -1
}
