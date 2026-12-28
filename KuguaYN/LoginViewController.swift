import UIKit
import WebKit

final class LoginViewController: UIViewController {

    private let scrollView = UIScrollView()
    private let box = UIStackView()

    private var headerCard: GlassView!
    private var loginCard: GlassView!
    private var savedCard: GlassView!

    // 账号登录
    private let unEdit = GlassTextField(placeholder: "请输入学号或账号")
    private let pwdEdit = GlassTextField(placeholder: "请输入密码", secure: true)
    private let eyeBtn = TapScaleButton(frame: .zero)
    private let loginBtn = GlassButton(title: "登 录", fontSize: 16, radius: 20)

    // 短信登录
    private let smsPhoneEdit = GlassTextField(placeholder: "绑定该账号的 11 位手机号")
    private let smsCodeEdit = GlassTextField(placeholder: "短信验证码")
    private let sendCodeBtn = GlassButton(title: "获取验证码", fontSize: 13, radius: 18)
    private let smsCapEdit = GlassTextField(placeholder: "图形验证码")
    private let smsCapHint = UILabel()
    private var capGlass: GlassView!
    private var smsCapWeb: WKWebView?
    private let smsLoginBtn = GlassButton(title: "验证码登录", fontSize: 16, radius: 20)

    // 账号登录 / 短信登录 切换
    private let tabAccountBtn = TapScaleButton(frame: .zero)
    private let tabSmsBtn = TapScaleButton(frame: .zero)
    private var accountPane: UIStackView!
    private var smsPane: UIStackView!
    private let paneHost = UIView()
    private var paneHeightConstraint: NSLayoutConstraint!

    // 进度
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let spinnerWrap = UIView()

    private var savedRowsStack: UIStackView!

    private var pwdVisible = false
    private var loginBusy = false
    private var entrancePlayed = false
    private var loginTabSms = false
    private var smsMode = false

    private var smsCountdown = 0
    private var smsCountTimer: Timer?
    private var opsidSms = ""
    private var opsidSmsPhone = ""
    private var opsidSmsAt: TimeInterval = 0
    private var opsidCode = ""

    deinit {
        smsCountTimer?.invalidate()
    }

    override func loadView() {
        view = GradientBackgroundView(colors: [
            UIColor(hex: 0xE6F6EC),
            UIColor(hex: 0xE6F6EC)
        ])
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.setNavigationBarHidden(true, animated: false)
        buildUI()

        if let first = loadAccounts().first {
            unEdit.text = first["un"] ?? ""
            pwdEdit.text = first["pwd"] ?? ""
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

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if paneHeightConstraint.constant <= 0 {
            let h = measurePaneHeight(loginTabSms ? smsPane : accountPane)
            if h > 0 { paneHeightConstraint.constant = h }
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

        // 顶部 Tab
        let tabRow = UIStackView(arrangedSubviews: [tabAccountBtn, tabSmsBtn])
        tabRow.axis = .horizontal
        tabRow.distribution = .fillEqually
        tabRow.spacing = 0
        tabRow.heightAnchor.constraint(equalToConstant: 36).isActive = true
        tabAccountBtn.setTitle("账号登录", for: .normal)
        tabSmsBtn.setTitle("短信登录", for: .normal)
        tabAccountBtn.addTarget(self, action: #selector(onTabAccount), for: .touchUpInside)
        tabSmsBtn.addTarget(self, action: #selector(onTabSms), for: .touchUpInside)
        loginStack.addArrangedSubview(tabRow)

        // 两个 pane 叠放在 paneHost，高度由 paneHeightConstraint 控制
        accountPane = makeAccountPane()
        smsPane = makeSmsPane()
        paneHost.translatesAutoresizingMaskIntoConstraints = false
        paneHost.clipsToBounds = false
        loginStack.addArrangedSubview(paneHost)
        paneHeightConstraint = paneHost.heightAnchor.constraint(equalToConstant: 0)
        paneHeightConstraint.isActive = true

        for (idx, pane) in [accountPane!, smsPane!].enumerated() {
            pane.translatesAutoresizingMaskIntoConstraints = false
            paneHost.addSubview(pane)
            NSLayoutConstraint.activate([
                pane.topAnchor.constraint(equalTo: paneHost.topAnchor),
                pane.leadingAnchor.constraint(equalTo: paneHost.leadingAnchor),
                pane.trailingAnchor.constraint(equalTo: paneHost.trailingAnchor)
            ])
            pane.isHidden = (idx == 1)
            pane.alpha = (idx == 1) ? 0 : 1
        }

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

        applyTabStyle()

        loginCard = makeGlassCard(loginStack, radius: 22)
        box.addArrangedSubview(loginCard)
        box.setCustomSpacing(14, after: loginCard)
    }

    private func makeAccountPane() -> UIStackView {
        let acc = UIStackView()
        acc.axis = .vertical
        acc.spacing = 8

        acc.addArrangedSubview(makeLabel("学号 / 账号", size: 12, color: UIColor(hex: 0x5E826D)))
        unEdit.heightAnchor.constraint(equalToConstant: 46).isActive = true
        acc.addArrangedSubview(unEdit)

        acc.addArrangedSubview(makeLabel("密码", size: 12, color: UIColor(hex: 0x5E826D)))
        let pwdWrap = UIView()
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

        acc.addArrangedSubview(pwdWrap)
        acc.setCustomSpacing(12, after: pwdWrap)

        loginBtn.heightAnchor.constraint(equalToConstant: 52).isActive = true
        loginBtn.addTarget(self, action: #selector(onLoginClick), for: .touchUpInside)
        acc.addArrangedSubview(loginBtn)
        return acc
    }

    private func makeSmsPane() -> UIStackView {
        let sms = UIStackView()
        sms.axis = .vertical
        sms.spacing = 8

        sms.addArrangedSubview(makeLabel("手机号", size: 12, color: UIColor(hex: 0x5E826D)))
        smsPhoneEdit.heightAnchor.constraint(equalToConstant: 46).isActive = true
        smsPhoneEdit.keyboardType = .phonePad
        smsPhoneEdit.textContentType = .telephoneNumber
        smsPhoneEdit.addTarget(self, action: #selector(onPhoneChanged), for: .editingChanged)
        sms.addArrangedSubview(smsPhoneEdit)

        sms.addArrangedSubview(makeLabel("短信验证码", size: 12, color: UIColor(hex: 0x5E826D)))
        let codeRow = UIStackView()
        codeRow.axis = .horizontal
        codeRow.spacing = 8
        smsCodeEdit.heightAnchor.constraint(equalToConstant: 46).isActive = true
        smsCodeEdit.keyboardType = .numberPad
        codeRow.addArrangedSubview(smsCodeEdit)
        sendCodeBtn.heightAnchor.constraint(equalToConstant: 46).isActive = true
        sendCodeBtn.widthAnchor.constraint(equalToConstant: 112).isActive = true
        sendCodeBtn.addTarget(self, action: #selector(onSendCodeClick), for: .touchUpInside)
        codeRow.addArrangedSubview(sendCodeBtn)
        sms.addArrangedSubview(codeRow)

        sms.addArrangedSubview(makeLabel("图形验证码", size: 12, color: UIColor(hex: 0x5E826D)))
        let capRow = UIStackView()
        capRow.axis = .horizontal
        capRow.spacing = 8
        smsCapEdit.heightAnchor.constraint(equalToConstant: 46).isActive = true
        capRow.addArrangedSubview(smsCapEdit)

        capGlass = GlassView(radius: 10,
                             c1: UIColor.white.withAlphaComponent(0.50),
                             c2: UIColor.white.withAlphaComponent(0.27),
                             stroke: UIColor.white.withAlphaComponent(0.80))
        capGlass.translatesAutoresizingMaskIntoConstraints = false
        capGlass.widthAnchor.constraint(equalToConstant: 124).isActive = true
        capGlass.heightAnchor.constraint(equalToConstant: 46).isActive = true
        capGlass.isUserInteractionEnabled = true
        capGlass.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(onCapTap)))

        smsCapHint.translatesAutoresizingMaskIntoConstraints = false
        smsCapHint.text = "点击加载"
        smsCapHint.font = UIFont.systemFont(ofSize: 12)
        smsCapHint.textColor = UIColor(hex: 0x5E826D)
        smsCapHint.textAlignment = .center
        capGlass.addSubview(smsCapHint)
        NSLayoutConstraint.activate([
            smsCapHint.centerXAnchor.constraint(equalTo: capGlass.centerXAnchor),
            smsCapHint.centerYAnchor.constraint(equalTo: capGlass.centerYAnchor)
        ])
        capRow.addArrangedSubview(capGlass)
        sms.addArrangedSubview(capRow)

        smsLoginBtn.heightAnchor.constraint(equalToConstant: 52).isActive = true
        smsLoginBtn.addTarget(self, action: #selector(onSmsLoginClick), for: .touchUpInside)
        sms.setCustomSpacing(12, after: capRow)
        sms.addArrangedSubview(smsLoginBtn)
        return sms
    }

    private func buildSavedCard() {
        let savedStack = UIStackView()
        savedStack.axis = .vertical
        savedStack.spacing = 8

        savedStack.addArrangedSubview(makeLabel("已保存账号（最多 2 个）", size: 12, color: UIColor(hex: 0x5E826D)))

        savedRowsStack = UIStackView()
        savedRowsStack.axis = .vertical
        savedRowsStack.spacing = 10
        savedStack.addArrangedSubview(savedRowsStack)

        savedCard = makeGlassCard(savedStack, radius: 22,
                                  pad: UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16))
        box.addArrangedSubview(savedCard)
    }

    // MARK: - saved accounts (最多保存 2 个账号)

    /// 已保存账号列表：UserDefaults 里存 JSON 字符串，按最近使用排序，最多 2 个。
    private func loadAccounts() -> [[String: String]] {
        let d = UserDefaults.standard
        if let s = d.string(forKey: "savedAccounts"),
           let data = s.data(using: .utf8),
           let arr = (try? JSONSerialization.jsonObject(with: data)) as? [[String: String]] {
            return Array(arr.prefix(2))
        }
        // 老版本单账号数据（un/pwd/name/org）迁移为一条记录
        let su = d.string(forKey: "un") ?? ""
        if su.isEmpty { return [] }
        let one: [String: String] = [
            "un": su,
            "pwd": d.string(forKey: "pwd") ?? "",
            "name": d.string(forKey: "name") ?? "",
            "org": d.string(forKey: "org") ?? ""
        ]
        if let data = try? JSONSerialization.data(withJSONObject: [one]),
           let s = String(data: data, encoding: .utf8) {
            d.set(s, forKey: "savedAccounts")
        }
        return [one]
    }

    private func saveAccountsList(_ list: [[String: String]]) {
        if let data = try? JSONSerialization.data(withJSONObject: list),
           let s = String(data: data, encoding: .utf8) {
            UserDefaults.standard.set(s, forKey: "savedAccounts")
        }
    }

    /// addIfMissing=true：密码登录成功，新账号插到最前，超过 2 个时挤掉最旧的；
    /// addIfMissing=false：短信登录，只更新已有账号（不占新位置、不清掉已存的密码、不挤掉别的账号）。
    private func storeAccount(un: String, pwd: String, name: String, org: String, addIfMissing: Bool) {
        var list = loadAccounts()
        let idx = list.firstIndex { ($0["un"] ?? "") == un }
        if let i = idx {
            let keepPwd = list[i]["pwd"] ?? ""
            list.remove(at: i)
            let item: [String: String] = [
                "un": un,
                "pwd": pwd.isEmpty ? keepPwd : pwd,
                "name": name,
                "org": org
            ]
            list.insert(item, at: addIfMissing ? 0 : min(i, list.count))
        } else if addIfMissing {
            list.insert(["un": un, "pwd": pwd, "name": name, "org": org], at: 0)
        }
        if list.count > 2 { list = Array(list.prefix(2)) }
        saveAccountsList(list)
        // 兼容老版本的“最近一次登录”键
        let d = UserDefaults.standard
        d.set(un, forKey: "un")
        d.set(pwd, forKey: "pwd")
        d.set(name, forKey: "name")
        d.set(org, forKey: "org")
    }

    private func updateSavedCard() {
        let accounts = loadAccounts()
        savedRowsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if accounts.isEmpty {
            savedCard.isHidden = true
            return
        }
        savedCard.isHidden = false
        for (i, acc) in accounts.enumerated() {
            savedRowsStack.addArrangedSubview(makeSavedRow(acc, index: i))
        }
    }

    private func makeSavedRow(_ acc: [String: String], index: Int) -> UIView {
        let nm = acc["name"] ?? ""
        let org = acc["org"] ?? ""
        let su = acc["un"] ?? ""
        let pw = acc["pwd"] ?? ""

        let rowStack = UIStackView()
        rowStack.axis = .vertical
        rowStack.spacing = 2

        let titleLabel = UILabel()
        let title = nm.isEmpty ? "已保存账号" : nm
        let attr = NSMutableAttributedString(string: title, attributes: [
            .font: UIFont.boldSystemFont(ofSize: 16),
            .foregroundColor: UIColor(hex: 0x153B26)
        ])
        if !org.isEmpty {
            attr.append(NSAttributedString(string: "  " + org, attributes: [
                .font: UIFont.systemFont(ofSize: 16 * 0.66),
                .foregroundColor: UIColor(hex: 0x5E826D)
            ]))
        }
        titleLabel.attributedText = attr
        rowStack.addArrangedSubview(titleLabel)

        let numLabel = UILabel()
        numLabel.font = UIFont.systemFont(ofSize: 12)
        numLabel.textColor = UIColor(hex: 0x335F49)
        numLabel.text = "学号 / 账号：" + su
        rowStack.addArrangedSubview(numLabel)

        let pwdLabel = UILabel()
        pwdLabel.font = UIFont.systemFont(ofSize: 11)
        pwdLabel.textColor = UIColor(hex: 0x6E8F7E)
        pwdLabel.text = pw.isEmpty
            ? "密码：未保存（请手动输入）· 点击卡片填入账号"
            : "密码：已保存（••••••）· 点击卡片填入"
        rowStack.addArrangedSubview(pwdLabel)

        let row = makeGlassCard(rowStack, radius: 16,
                                pad: UIEdgeInsets(top: 10, left: 12, bottom: 10, right: 12))
        row.tag = index
        row.isUserInteractionEnabled = true
        row.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(onAccountRowTap(_:))))
        return row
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

    // MARK: - tab switch

    private func applyTabStyle() {
        let active = UIColor(hex: 0x153B26)
        let inactive = UIColor(hex: 0x8AA697)
        tabAccountBtn.setTitleColor(loginTabSms ? inactive : active, for: .normal)
        tabSmsBtn.setTitleColor(loginTabSms ? active : inactive, for: .normal)
        tabAccountBtn.titleLabel?.font = loginTabSms
            ? UIFont.systemFont(ofSize: 16)
            : UIFont.boldSystemFont(ofSize: 16)
        tabSmsBtn.titleLabel?.font = loginTabSms
            ? UIFont.boldSystemFont(ofSize: 16)
            : UIFont.systemFont(ofSize: 16)
    }

    private func measurePaneHeight(_ pane: UIView) -> CGFloat {
        let w = paneHost.bounds.width > 0 ? paneHost.bounds.width : max(1, view.bounds.width - 72)
        let sz = pane.systemLayoutSizeFitting(CGSize(width: w, height: 0),
                                              withHorizontalFittingPriority: .required,
                                              verticalFittingPriority: .fittingSizeLevel)
        return ceil(sz.height)
    }

    @objc private func onTabAccount() { setLoginTab(false) }
    @objc private func onTabSms() { setLoginTab(true) }

    private func setLoginTab(_ sms: Bool) {
        let changed = (loginTabSms != sms)
        loginTabSms = sms
        smsMode = sms
        applyTabStyle()

        if sms {
            let ph = (smsPhoneEdit.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if smsCapWeb == nil && isValidPhone(ph) { loadCaptchaAsync() }
        }
        if !changed { return }

        let hide = sms ? accountPane! : smsPane!
        let show = sms ? smsPane! : accountPane!

        hide.layer.removeAllAnimations()
        show.layer.removeAllAnimations()

        // 旧卡片收回（缩小 + 淡出）
        UIView.animate(withDuration: 0.13, delay: 0, options: [.curveEaseIn]) {
            hide.transform = CGAffineTransform(scaleX: 0.86, y: 0.86)
            hide.alpha = 0
        }
        // 新卡片弹出（回弹）
        show.isHidden = false
        show.alpha = 0
        show.transform = CGAffineTransform(scaleX: 0.86, y: 0.86)
        UIView.animate(withDuration: 0.32, delay: 0.091,
                       usingSpringWithDamping: 0.72, initialSpringVelocity: 0.5,
                       options: [.allowUserInteraction]) {
            show.alpha = 1
            show.transform = .identity
        }
        // 卡片高度平滑过渡
        let target = measurePaneHeight(show)
        UIView.animate(withDuration: 0.23, delay: 0, options: [.curveEaseOut, .allowUserInteraction]) {
            self.paneHeightConstraint.constant = target
            self.view.layoutIfNeeded()
        }
        // 收回动画结束后隐藏旧 pane
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.155) { [weak self] in
            guard let self = self else { return }
            if (self.loginTabSms && sms) || (!self.loginTabSms && !sms) {
                hide.isHidden = true
                hide.alpha = 0
                hide.transform = .identity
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

    @objc private func onAccountRowTap(_ g: UITapGestureRecognizer) {
        let accounts = loadAccounts()
        let i = g.view?.tag ?? -1
        guard i >= 0 && i < accounts.count else { return }
        let acc = accounts[i]
        unEdit.text = acc["un"] ?? ""
        pwdEdit.text = acc["pwd"] ?? ""
        pwdVisible = false
        pwdEdit.isSecureTextEntry = true
        eyeBtn.setTitle("显示", for: .normal)
        showKuguaToast("已填入账号：" + (acc["un"] ?? ""))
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
                self.storeAccount(un: un, pwd: pw, name: name,
                                  org: Api.shared.lastLoginOrg, addIfMissing: true)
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

    // MARK: - SMS login

    private func isValidPhone(_ s: String) -> Bool {
        return s.range(of: "^1\\d{10}$", options: .regularExpression) != nil
    }

    private func prepareOpsid(_ phone: String, force: Bool = false) throws -> String {
        let now = Date().timeIntervalSince1970
        if !force, opsidSmsPhone == phone, !opsidSms.isEmpty, now - opsidSmsAt < 480 {
            return opsidSms
        }
        let op = try Api.shared.fetchCaptchaOpsid(phone: phone)
        opsidSms = op
        opsidSmsPhone = phone
        opsidSmsAt = now
        return op
    }

    @objc private func onPhoneChanged() {
        let phone = (smsPhoneEdit.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !isValidPhone(phone) { return }
        if infoPhoneNeedsReload(phone) { loadCaptchaAsync() }
    }

    private func infoPhoneNeedsReload(_ phone: String) -> Bool {
        return opsidSmsPhone != phone || smsCapWeb == nil
    }

    @objc private func onCapTap() {
        let phone = (smsPhoneEdit.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !isValidPhone(phone) {
            showKuguaToast("请输入 11 位手机号")
            return
        }
        loadCaptchaAsync()
    }

    private func loadCaptchaAsync() {
        let phone = (smsPhoneEdit.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !isValidPhone(phone) { return }
        DispatchQueue.global().async { [weak self] in
            guard let self = self else { return }
            do {
                let opsid = try self.prepareOpsid(phone)
                let svg = try Api.shared.fetchCaptchaSvg(opsid: opsid)
                DispatchQueue.main.async {
                    if self.smsCapWeb == nil || self.opsidSmsPhone == phone {
                        self.showCaptchaSvg(svg)
                    }
                }
            } catch {
                LogCenter.add("图形验证码加载失败：" + error.localizedDescription)
                DispatchQueue.main.async { showKuguaToast("图形验证码加载失败") }
            }
        }
    }

    private func showCaptchaSvg(_ svg: String) {
        if smsCapWeb == nil {
            let cfg = WKWebViewConfiguration()
            let prefs = WKWebpagePreferences()
            prefs.allowsContentJavaScript = false
            cfg.defaultWebpagePreferences = prefs
            let wv = WKWebView(frame: .zero, configuration: cfg)
            wv.isOpaque = false
            wv.backgroundColor = .clear
            wv.scrollView.backgroundColor = .clear
            wv.scrollView.isScrollEnabled = false
            wv.isUserInteractionEnabled = false
            wv.translatesAutoresizingMaskIntoConstraints = false
            capGlass.addSubview(wv)
            NSLayoutConstraint.activate([
                wv.topAnchor.constraint(equalTo: capGlass.topAnchor, constant: 2),
                wv.bottomAnchor.constraint(equalTo: capGlass.bottomAnchor, constant: -2),
                wv.leadingAnchor.constraint(equalTo: capGlass.leadingAnchor, constant: 2),
                wv.trailingAnchor.constraint(equalTo: capGlass.trailingAnchor, constant: -2)
            ])
            smsCapWeb = wv
        }
        smsCapHint.isHidden = true
        let html = "<html><head><meta name='viewport' content='width=device-width,initial-scale=1'>"
            + "<style>html,body{margin:0;padding:0;background:transparent;overflow:hidden;}"
            + "svg{width:100%;height:100%;display:block;}</style></head><body>" + svg + "</body></html>"
        smsCapWeb?.loadHTMLString(html, baseURL: nil)
    }

    @objc private func onSendCodeClick() {
        if loginBusy || smsCountdown > 0 { return }
        let phone = (smsPhoneEdit.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !isValidPhone(phone) {
            showKuguaToast("请输入 11 位手机号")
            return
        }
        let cap = (smsCapEdit.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        view.endEditing(true)
        LogCenter.add("开始获取短信验证码：" + phone)
        DispatchQueue.global().async { [weak self] in
            guard let self = self else { return }
            do {
                var opsid = try self.prepareOpsid(phone)
                var res = Api.shared.smsSendRaw(phone: phone, opsid: opsid, captcha: cap)
                if res.status == 400 {
                    opsid = try self.prepareOpsid(phone, force: true)
                    res = Api.shared.smsSendRaw(phone: phone, opsid: opsid, captcha: cap)
                }
                let st = res.status
                let msg = res.message
                DispatchQueue.main.async {
                    if st == 200 {
                        self.opsidCode = opsid
                        LogCenter.add("短信验证码已发送：" + phone)
                        self.smsCapEdit.text = ""
                        showKuguaToast("短信验证码已发送（5 分钟内有效）")
                        self.startSmsCountdown()
                    } else if st == 2002 || st == 2003 || st == 2014 {
                        let tip = msg.isEmpty ? "需要图形验证码" : msg
                        LogCenter.add("获取短信验证码需要图形验证码：" + tip)
                        showKuguaToast(tip)
                        self.loadCaptchaAsync()
                    } else {
                        let tip = msg.isEmpty ? "发送失败（\(st)）" : msg
                        LogCenter.add("获取短信验证码失败：" + tip)
                        showKuguaToast("发送失败：" + tip)
                    }
                }
            } catch {
                LogCenter.add("获取短信验证码失败：" + error.localizedDescription)
                DispatchQueue.main.async { showKuguaToast("发送失败：" + error.localizedDescription) }
            }
        }
    }

    private func startSmsCountdown() {
        smsCountdown = 60
        sendCodeBtn.isEnabled = false
        sendCodeBtn.alpha = 0.55
        sendCodeBtn.setTitle("60s", for: .normal)
        smsCountTimer?.invalidate()
        smsCountTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.smsCountdown -= 1
            if self.smsCountdown <= 0 {
                self.smsCountTimer?.invalidate()
                self.smsCountTimer = nil
                self.smsCountdown = 0
                self.sendCodeBtn.setTitle("获取验证码", for: .normal)
                self.sendCodeBtn.isEnabled = !self.loginBusy
                self.sendCodeBtn.alpha = self.loginBusy ? 0.55 : 1
            } else {
                self.sendCodeBtn.setTitle("\(self.smsCountdown)s", for: .normal)
            }
        }
    }

    @objc private func onSmsLoginClick() {
        if loginBusy { return }
        let phone = (smsPhoneEdit.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let code = (smsCodeEdit.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !isValidPhone(phone) {
            showKuguaToast("请输入 11 位手机号")
            return
        }
        if code.isEmpty {
            showKuguaToast("请输入短信验证码")
            return
        }
        view.endEditing(true)
        setLoginBusy(true)
        showKuguaToast("正在登录…")
        LogCenter.add("开始短信登录：" + phone)

        DispatchQueue.global().async { [weak self] in
            guard let self = self else { return }
            do {
                var opsid = self.opsidCode
                if opsid.isEmpty {
                    opsid = try self.prepareOpsid(phone)
                }
                let name = try Api.shared.smsLogin(phone: phone, code: code, opsid: opsid)
                let num = Api.shared.lastLoginUserNumber.isEmpty ? phone : Api.shared.lastLoginUserNumber
                self.storeAccount(un: num, pwd: "", name: name,
                                  org: Api.shared.lastLoginOrg, addIfMissing: false)
                LogCenter.add("登录成功：" + name + "（" + num + "）")
                DispatchQueue.main.async {
                    self.setLoginBusy(false)
                    let vc = MainViewController()
                    vc.un = num
                    vc.name = name
                    self.navigationController?.setViewControllers([vc], animated: true)
                }
            } catch {
                LogCenter.add("短信登录失败：" + error.localizedDescription)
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

        smsLoginBtn.isEnabled = !busy
        smsLoginBtn.alpha = busy ? 0.6 : 1
        smsLoginBtn.setTitle(busy ? "登录中…" : "验证码登录", for: .normal)

        spinnerWrap.isHidden = !busy
        if busy { spinner.startAnimating() } else { spinner.stopAnimating() }

        unEdit.isEnabled = !busy
        pwdEdit.isEnabled = !busy
        smsPhoneEdit.isEnabled = !busy
        smsCodeEdit.isEnabled = !busy
        smsCapEdit.isEnabled = !busy
        if !(smsCountdown > 0) {
            sendCodeBtn.isEnabled = !busy
            sendCodeBtn.alpha = busy ? 0.55 : 1
        }
    }
}
