import UIKit

final class LoginViewController: UIViewController {

    private let scrollView = UIScrollView()
    private let box = UIStackView()

    private var headerCard: GlassView!
    private var loginCard: GlassView!
    private var savedCard: GlassView!

    private let unEdit = GlassTextField(placeholder: "请输入学号或账号")
    private let pwdEdit = GlassTextField(placeholder: "请输入密码", secure: true)
    private let eyeBtn = TapScaleButton(frame: .zero)
    private let loginBtn = GlassButton(title: "登 录", fontSize: 16, radius: 20)
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let spinnerWrap = UIView()

    private let savedNameLabel = UILabel()
    private let savedNumLabel = UILabel()
    private let savedPwdLabel = UILabel()

    private var pwdVisible = false
    private var loginBusy = false
    private var entrancePlayed = false

    override func loadView() {
        view = GradientBackgroundView(colors: [
            UIColor(hex: 0xEAF8EF),
            UIColor(hex: 0xD2EEDD),
            UIColor(hex: 0xB9E3CB)
        ])
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.setNavigationBarHidden(true, animated: false)
        buildUI()

        let d = UserDefaults.standard
        let su = d.string(forKey: "un") ?? ""
        if !su.isEmpty {
            unEdit.text = su
            pwdEdit.text = d.string(forKey: "pwd") ?? ""
        }
        updateSavedCard()

        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !entrancePlayed {
            entrancePlayed = true
            playLoginEntrance()
        }
    }

    // MARK: - UI

    private func buildUI() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        scrollView.showsVerticalScrollIndicator = false
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        box.axis = .vertical
        box.spacing = 0
        box.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(box)
        NSLayoutConstraint.activate([
            box.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 34),
            box.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 18),
            box.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -18),
            box.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -28)
        ])

        buildHeaderCard()
        buildLoginCard()
        buildSavedCard()
    }

    private func buildHeaderCard() {
        let headerStack = UIStackView()
        headerStack.axis = .vertical
        headerStack.alignment = .center
        headerStack.spacing = 8

        let icon = UIImageView(image: UIImage(named: "logo"))
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 96).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 96).isActive = true
        icon.layer.cornerRadius = 24
        icon.clipsToBounds = true
        headerStack.addArrangedSubview(icon)

        headerStack.addArrangedSubview(makeLabel("苦瓜YN", size: 28, weight: .bold, color: UIColor(hex: 0x153B26)))
        headerStack.addArrangedSubview(makeLabel("智慧校园 · 假条小助手", size: 13, color: UIColor(hex: 0x5E826D)))

        headerCard = makeGlassCard(headerStack, radius: 22)
        box.addArrangedSubview(headerCard)
        box.setCustomSpacing(14, after: headerCard)
    }

    private func buildLoginCard() {
        let loginStack = UIStackView()
        loginStack.axis = .vertical
        loginStack.spacing = 8

        loginStack.addArrangedSubview(makeLabel("账号登录", size: 18, weight: .bold))
        loginStack.addArrangedSubview(makeLabel("学号 / 账号", size: 12, color: UIColor(hex: 0x5E826D)))

        unEdit.heightAnchor.constraint(equalToConstant: 46).isActive = true
        loginStack.addArrangedSubview(unEdit)

        loginStack.addArrangedSubview(makeLabel("密码", size: 12, color: UIColor(hex: 0x5E826D)))

        let pwdWrap = UIView()
        pwdWrap.translatesAutoresizingMaskIntoConstraints = false
        pwdWrap.heightAnchor.constraint(equalToConstant: 46).isActive = true

        pwdEdit.translatesAutoresizingMaskIntoConstraints = false
        pwdEdit.setRightAccessoryWidth(56)
        pwdWrap.addSubview(pwdEdit)
        NSLayoutConstraint.activate([
            pwdEdit.leadingAnchor.constraint(equalTo: pwdWrap.leadingAnchor),
            pwdEdit.trailingAnchor.constraint(equalTo: pwdWrap.trailingAnchor),
            pwdEdit.topAnchor.constraint(equalTo: pwdWrap.topAnchor),
            pwdEdit.bottomAnchor.constraint(equalTo: pwdWrap.bottomAnchor)
        ])

        eyeBtn.setTitle("显示", for: .normal)
        eyeBtn.setTitleColor(UIColor(hex: 0x2E7A52), for: .normal)
        eyeBtn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 13)
        eyeBtn.translatesAutoresizingMaskIntoConstraints = false
        eyeBtn.addTarget(self, action: #selector(togglePwd), for: .touchUpInside)
        pwdWrap.addSubview(eyeBtn)
        NSLayoutConstraint.activate([
            eyeBtn.trailingAnchor.constraint(equalTo: pwdWrap.trailingAnchor, constant: -6),
            eyeBtn.centerYAnchor.constraint(equalTo: pwdWrap.centerYAnchor),
            eyeBtn.heightAnchor.constraint(equalToConstant: 42),
            eyeBtn.widthAnchor.constraint(equalToConstant: 52)
        ])

        loginStack.addArrangedSubview(pwdWrap)
        loginStack.setCustomSpacing(14, after: pwdWrap)

        loginBtn.heightAnchor.constraint(equalToConstant: 52).isActive = true
        loginBtn.addTarget(self, action: #selector(onLoginClick), for: .touchUpInside)
        loginStack.addArrangedSubview(loginBtn)

        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinnerWrap.translatesAutoresizingMaskIntoConstraints = false
        spinnerWrap.addSubview(spinner)
        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: spinnerWrap.centerXAnchor),
            spinner.topAnchor.constraint(equalTo: spinnerWrap.topAnchor, constant: 6),
            spinner.bottomAnchor.constraint(equalTo: spinnerWrap.bottomAnchor, constant: -2)
        ])
        spinnerWrap.isHidden = true
        loginStack.addArrangedSubview(spinnerWrap)

        loginCard = makeGlassCard(loginStack, radius: 22)
        box.addArrangedSubview(loginCard)
        box.setCustomSpacing(14, after: loginCard)
    }

    private func buildSavedCard() {
        let savedStack = UIStackView()
        savedStack.axis = .vertical
        savedStack.spacing = 2

        savedStack.addArrangedSubview(makeLabel("已保存账号", size: 13, color: UIColor(hex: 0x5E826D)))

        savedNameLabel.font = UIFont.boldSystemFont(ofSize: 18)
        savedNameLabel.textColor = UIColor(hex: 0x153B26)
        savedStack.addArrangedSubview(savedNameLabel)

        savedNumLabel.font = UIFont.systemFont(ofSize: 14)
        savedNumLabel.textColor = UIColor(hex: 0x335F49)
        savedStack.addArrangedSubview(savedNumLabel)

        savedPwdLabel.font = UIFont.systemFont(ofSize: 12)
        savedPwdLabel.textColor = UIColor(hex: 0x6E8F7E)
        savedStack.addArrangedSubview(savedPwdLabel)

        savedStack.addArrangedSubview(makeLabel("点击卡片填入账号密码", size: 11, color: UIColor(hex: 0x7E9C8C)))
        savedStack.setCustomSpacing(8, after: savedPwdLabel)

        savedCard = makeGlassCard(savedStack, radius: 22)
        savedCard.isUserInteractionEnabled = true
        savedCard.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(onSavedTap)))
        box.addArrangedSubview(savedCard)
    }

    // MARK: - saved account

    private func updateSavedCard() {
        let d = UserDefaults.standard
        let su = d.string(forKey: "un") ?? ""
        if su.isEmpty {
            savedCard.isHidden = true
            return
        }
        savedCard.isHidden = false
        let nm = d.string(forKey: "name") ?? ""
        savedNameLabel.text = nm.isEmpty ? "已保存账号" : nm
        savedNumLabel.text = "学号 / 账号：" + su
        savedPwdLabel.text = "密码：已保存（••••••）"
    }

    private func playLoginEntrance() {
        let saved: UIView? = (savedCard != nil && !savedCard.isHidden) ? savedCard : nil
        let cards: [UIView?] = [headerCard, loginCard, saved]
        for (i, c) in cards.enumerated() {
            guard let v = c else { continue }
            v.alpha = 0
            v.transform = CGAffineTransform(translationX: 0, y: 120)
            UIView.animate(withDuration: 0.7,
                           delay: 0.1 * Double(i),
                           usingSpringWithDamping: 0.75,
                           initialSpringVelocity: 0.5,
                           options: [.curveEaseOut, .allowUserInteraction]) {
                v.alpha = 1
                v.transform = .identity
            }
        }
    }

    // MARK: - actions

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    @objc private func togglePwd() {
        pwdVisible.toggle()
        let t = pwdEdit.text
        pwdEdit.isSecureTextEntry = !pwdVisible
        pwdEdit.text = t
        eyeBtn.setTitle(pwdVisible ? "隐藏" : "显示", for: .normal)
    }

    @objc private func onSavedTap() {
        let d = UserDefaults.standard
        let su = d.string(forKey: "un") ?? ""
        if su.isEmpty { return }
        unEdit.text = su
        pwdEdit.text = d.string(forKey: "pwd") ?? ""
        pwdVisible = false
        pwdEdit.isSecureTextEntry = true
        eyeBtn.setTitle("显示", for: .normal)
        showKuguaToast("已填入已保存账号")
    }

    @objc private func onLoginClick() {
        if loginBusy { return }
        let un = (unEdit.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let pw = pwdEdit.text ?? ""
        if un.isEmpty || pw.isEmpty {
            showKuguaToast("请输入账号和密码")
            return
        }
        view.endEditing(true)
        setLoginBusy(true)
        showKuguaToast("正在登录…")
        LogCenter.add("开始登录：" + un)

        DispatchQueue.global().async { [weak self] in
            guard let self = self else { return }
            do {
                let name = try Api.shared.login(un: un, pwd: pw)
                let d = UserDefaults.standard
                d.set(un, forKey: "un")
                d.set(pw, forKey: "pwd")
                d.set(name, forKey: "name")
                LogCenter.add("登录成功：" + name + "（" + un + "）")
                DispatchQueue.main.async {
                    self.setLoginBusy(false)
                    let vc = MainViewController()
                    vc.un = un
                    vc.name = name
                    self.navigationController?.setViewControllers([vc], animated: true)
                }
            } catch {
                LogCenter.add("登录失败：" + error.localizedDescription)
                DispatchQueue.main.async {
                    self.setLoginBusy(false)
                    showKuguaToast("登录失败：" + error.localizedDescription)
                }
            }
        }
    }

    private func setLoginBusy(_ busy: Bool) {
        loginBusy = busy
        loginBtn.isEnabled = !busy
        loginBtn.alpha = busy ? 0.6 : 1
        loginBtn.setTitle(busy ? "登录中…" : "登 录", for: .normal)
        spinnerWrap.isHidden = !busy
        if busy {
            spinner.startAnimating()
        } else {
            spinner.stopAnimating()
        }
        unEdit.isEnabled = !busy
        pwdEdit.isEnabled = !busy
    }
}
