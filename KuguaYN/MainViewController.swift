import UIKit

final class MainViewController: UIViewController, UIGestureRecognizerDelegate {

    let api = Api.shared
    var un: String = ""
    var name: String = ""

    var leaves: [Leave] = []
    var checks: [String: Bool] = [:]
    var checkButtons: [String: UIButton] = [:]
    var selfApproved: Set<String> = []

    var syncTargets: [String: Leave] = [:]
    var monitorState: [String: String] = [:]
    let stateLock = NSLock()
    var monitorRun = false
    var monitorThread: Thread?
    var monitorKick = false
    var monitorToken: String?
    var monitorTokenAt = Date.distantPast
    var monitorLastCheck = ""
    var lastMonitorErr: String?

    var gateRows: [GateRow] = []
    var queryLastCheck = ""
    var queryLoading = false

    var actionBusy = false
    var activePanel = ""
    let panelHeight: CGFloat = 210

    var rootStack = UIStackView()
    var stackBottom: NSLayoutConstraint?

    var logoutBtn: GlassButton!
    var nameLabel: UILabel!
    var numLabel: UILabel!
    var refreshBtn: GlassButton!
    let listScroll = UIScrollView()
    var listStack = UIStackView()
    var approveBtn: GlassButton!
    var recoverBtn: GlassButton!
    var logToggle: GlassButton!
    var queryToggle: GlassButton!
    var monitorToggle: GlassButton!

    var logPanel: GlassView!
    var logScroll = UIScrollView()
    var logLabel = UILabel()
    var queryPanel: GlassView!
    var queryTitle: UILabel!
    var queryScroll = UIScrollView()
    var queryStack = UIStackView()
    var monitorPanel: GlassView!
    var monitorTitle: UILabel!
    var monitorScroll = UIScrollView()
    var monitorStack = UIStackView()

    var popupOverlay: UIView?
    var popupBox: UIView?
    var notifAsked = false

    // MARK: - lifecycle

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
        if let arr = UserDefaults.standard.stringArray(forKey: "selfApproved") {
            selfApproved = Set(arr)
        }
        buildUI()
        NotificationCenter.default.addObserver(self, selector: #selector(onLogChanged(_:)),
                                               name: .kuguaLogChanged, object: nil)
        logLabel.text = LogCenter.text
        renderList()
        refreshLeavesAsync()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !notifAsked {
            notifAsked = true
            requestNotifPermissionIfNeeded()
        }
    }

    // MARK: - UI

    private func buildUI() {
        rootStack.axis = .vertical
        rootStack.alignment = .fill
        rootStack.spacing = 0
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(rootStack)

        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: safe.topAnchor, constant: 14),
            rootStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            rootStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14)
        ])
        stackBottom = rootStack.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -8)
        stackBottom?.isActive = true

        // top bar: logout at top-left
        let topBar = UIView()
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.heightAnchor.constraint(equalToConstant: 48).isActive = true

        logoutBtn = makeGlassPill("退出账号")
        logoutBtn.translatesAutoresizingMaskIntoConstraints = false
        logoutBtn.addTarget(self, action: #selector(onLogoutTap), for: .touchUpInside)
        topBar.addSubview(logoutBtn)
        NSLayoutConstraint.activate([
            logoutBtn.leadingAnchor.constraint(equalTo: topBar.leadingAnchor),
            logoutBtn.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            logoutBtn.widthAnchor.constraint(equalToConstant: 92),
            logoutBtn.heightAnchor.constraint(equalToConstant: 34)
        ])

        let titleLabel = makeLabel("苦瓜YN", size: 20, weight: .bold, color: UIColor(hex: 0x153B26))
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.centerXAnchor.constraint(equalTo: topBar.centerXAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: topBar.centerYAnchor)
        ])
        rootStack.addArrangedSubview(topBar)
        rootStack.setCustomSpacing(6, after: topBar)

        // user card
        let userRow = UIStackView()
        userRow.axis = .horizontal
        userRow.alignment = .center
        userRow.spacing = 8
        nameLabel = makeLabel(name.isEmpty ? un : name, size: 17, weight: .bold, color: UIColor(hex: 0x153B26))
        numLabel = makeLabel(un + "  ·  已登录", size: 13, color: UIColor(hex: 0x416753))
        userRow.addArrangedSubview(nameLabel)
        userRow.addArrangedSubview(numLabel)
        let userCard = makeGlassCard(userRow, radius: 20, pad: UIEdgeInsets(top: 10, left: 14, bottom: 10, right: 14))
        rootStack.addArrangedSubview(userCard)
        rootStack.setCustomSpacing(10, after: userCard)

        // section row
        let secRow = UIStackView()
        secRow.axis = .horizontal
        secRow.alignment = .center
        secRow.spacing = 8
        let secTitle = makeLabel("最近待审核的假条", size: 15, weight: .bold, color: UIColor(hex: 0x153B26))
        secTitle.setContentHuggingPriority(.defaultLow, for: .horizontal)
        refreshBtn = makeGlassPill("刷新")
        refreshBtn.translatesAutoresizingMaskIntoConstraints = false
        refreshBtn.widthAnchor.constraint(equalToConstant: 66).isActive = true
        refreshBtn.heightAnchor.constraint(equalToConstant: 30).isActive = true
        refreshBtn.addTarget(self, action: #selector(onRefreshTap), for: .touchUpInside)
        secRow.addArrangedSubview(secTitle)
        secRow.addArrangedSubview(refreshBtn)
        rootStack.addArrangedSubview(secRow)
        rootStack.setCustomSpacing(6, after: secRow)

        // leave list
        listScroll.translatesAutoresizingMaskIntoConstraints = false
        listScroll.alwaysBounceVertical = true
        listScroll.showsVerticalScrollIndicator = false
        listScroll.setContentHuggingPriority(UILayoutPriority(1), for: .vertical)
        listScroll.setContentCompressionResistancePriority(UILayoutPriority(1), for: .vertical)

        listStack.axis = .vertical
        listStack.spacing = 10
        listStack.translatesAutoresizingMaskIntoConstraints = false
        listScroll.addSubview(listStack)
        NSLayoutConstraint.activate([
            listStack.topAnchor.constraint(equalTo: listScroll.contentLayoutGuide.topAnchor, constant: 8),
            listStack.leadingAnchor.constraint(equalTo: listScroll.contentLayoutGuide.leadingAnchor),
            listStack.trailingAnchor.constraint(equalTo: listScroll.contentLayoutGuide.trailingAnchor),
            listStack.bottomAnchor.constraint(equalTo: listScroll.contentLayoutGuide.bottomAnchor),
            listStack.widthAnchor.constraint(equalTo: listScroll.frameLayoutGuide.widthAnchor)
        ])
        rootStack.addArrangedSubview(listScroll)
        rootStack.setCustomSpacing(4, after: listScroll)

        // action buttons
        let btnRow = UIStackView()
        btnRow.axis = .horizontal
        btnRow.distribution = .fillEqually
        btnRow.spacing = 12
        approveBtn = GlassButton(title: "通 过", fontSize: 16, bold: true, radius: 20)
        recoverBtn = GlassButton(title: "追 回", fontSize: 16, bold: true, radius: 20)
        approveBtn.heightAnchor.constraint(equalToConstant: 50).isActive = true
        recoverBtn.heightAnchor.constraint(equalToConstant: 50).isActive = true
        approveBtn.addTarget(self, action: #selector(onApproveClick), for: .touchUpInside)
        recoverBtn.addTarget(self, action: #selector(onRecallClick), for: .touchUpInside)
        btnRow.addArrangedSubview(approveBtn)
        btnRow.addArrangedSubview(recoverBtn)
        rootStack.addArrangedSubview(btnRow)
        rootStack.setCustomSpacing(8, after: btnRow)

        // tool row: 日志 / 查询 / 监控
        let toolRow = UIStackView()
        toolRow.axis = .horizontal
        toolRow.distribution = .fillEqually
        toolRow.spacing = 8
        logToggle = makeGlassPill("日志 ▲")
        queryToggle = makeGlassPill("查询 ▲")
        monitorToggle = makeGlassPill("监控 ▲")
        logToggle.addTarget(self, action: #selector(toggleLogPanel), for: .touchUpInside)
        queryToggle.addTarget(self, action: #selector(toggleQueryPanel), for: .touchUpInside)
        monitorToggle.addTarget(self, action: #selector(toggleMonitorPanel), for: .touchUpInside)
        let toolButtons: [GlassButton] = [logToggle, queryToggle, monitorToggle]
        for b in toolButtons {
            b.heightAnchor.constraint(equalToConstant: 38).isActive = true
            toolRow.addArrangedSubview(b)
        }
        rootStack.addArrangedSubview(toolRow)

        buildPanels()
    }

    private func makeGlassPill(_ title: String) -> GlassButton {
        return GlassButton(title: title, fontSize: 12, bold: true, radius: 18,
                           c1: UIColor.white.withAlphaComponent(0.32),
                           c2: UIColor.white.withAlphaComponent(0.11),
                           stroke: UIColor.white.withAlphaComponent(0.55),
                           titleColor: UIColor(hex: 0x1B4630))
    }

    // MARK: - list rendering

    func renderList() {
        listStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        checks.removeAll()
        checkButtons.removeAll()

        if leaves.isEmpty {
            let holder = UIView()
            let l = makeLabel("暂无待审核的假条\n请在智慧校园申请后点「刷新」", size: 14, color: UIColor(hex: 0x6E8F7E), lines: 0)
            l.textAlignment = .center
            l.translatesAutoresizingMaskIntoConstraints = false
            holder.addSubview(l)
            NSLayoutConstraint.activate([
                l.topAnchor.constraint(equalTo: holder.topAnchor, constant: 40),
                l.bottomAnchor.constraint(equalTo: holder.bottomAnchor, constant: -40),
                l.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 16),
                l.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -16)
            ])
            listStack.addArrangedSubview(holder)
            return
        }

        var rowViews: [UIView] = []
        for lv in leaves {
            let card = LeaveCard(radius: 16,
                                 c1: UIColor.white.withAlphaComponent(0.85),
                                 c2: UIColor.white.withAlphaComponent(0.60),
                                 stroke: UIColor.white.withAlphaComponent(0.60))
            card.leaveId = lv.id

            let h = UIStackView()
            h.axis = .horizontal
            h.alignment = .center
            h.spacing = 6
            h.isLayoutMarginsRelativeArrangement = true
            h.layoutMargins = UIEdgeInsets(top: 12, left: 8, bottom: 12, right: 10)
            h.translatesAutoresizingMaskIntoConstraints = false
            card.addSubview(h)
            NSLayoutConstraint.activate([
                h.leadingAnchor.constraint(equalTo: card.leadingAnchor),
                h.trailingAnchor.constraint(equalTo: card.trailingAnchor),
                h.topAnchor.constraint(equalTo: card.topAnchor),
                h.bottomAnchor.constraint(equalTo: card.bottomAnchor)
            ])

            let cb = TapScaleButton()
            cb.key = lv.id
            cb.setImage(UIImage(systemName: "square",
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 22, weight: .semibold))?.withRenderingMode(.alwaysTemplate),
                        for: .normal)
            cb.tintColor = UIColor(hex: 0x2E8B57)
            cb.translatesAutoresizingMaskIntoConstraints = false
            cb.widthAnchor.constraint(equalToConstant: 34).isActive = true
            cb.heightAnchor.constraint(equalToConstant: 34).isActive = true
            cb.addTarget(self, action: #selector(onCheckTap(_:)), for: .touchUpInside)
            checkButtons[lv.id] = cb

            let col = UIStackView()
            col.axis = .vertical
            col.spacing = 2
            col.setContentHuggingPriority(.defaultLow, for: .horizontal)

            let titleText = (lv.leaveType.isEmpty ? "请假" : lv.leaveType) + " · " + lv.leaveReason
            let title = makeLabel(titleText, size: 15, weight: .bold, color: UIColor(hex: 0x123A25))
            title.lineBreakMode = .byTruncatingTail
            let time = makeLabel(lv.leaveStart + "  ~  " + lv.leaveEnd, size: 13, color: UIColor(hex: 0x335F49))
            let metaText = "状态：" + lv.statusName + (lv.allowMinute.isEmpty ? "" : "    " + lv.allowMinute)
            let meta = makeLabel(metaText, size: 11, color: UIColor(hex: 0x6E8F7E))
            col.addArrangedSubview(title)
            col.addArrangedSubview(time)
            col.addArrangedSubview(meta)

            h.addArrangedSubview(cb)
            h.addArrangedSubview(col)

            if selfApproved.contains(lv.id) {
                let badge = UILabel()
                badge.text = "自批"
                badge.font = UIFont.boldSystemFont(ofSize: 12)
                badge.textColor = .white
                badge.textAlignment = .center
                badge.backgroundColor = UIColor(hex: 0xF2A33A)
                badge.layer.cornerRadius = 10
                badge.layer.masksToBounds = true
                badge.layer.borderWidth = 1
                badge.layer.borderColor = UIColor.white.withAlphaComponent(0.55).cgColor
                badge.translatesAutoresizingMaskIntoConstraints = false
                badge.widthAnchor.constraint(equalToConstant: 44).isActive = true
                badge.heightAnchor.constraint(equalToConstant: 26).isActive = true
                h.addArrangedSubview(badge)
            }

            let tap = UITapGestureRecognizer(target: self, action: #selector(onRowTap(_:)))
            tap.delegate = self
            card.addGestureRecognizer(tap)

            listStack.addArrangedSubview(card)
            rowViews.append(card)
        }

        // 刷新后卡片逐张弹出
        for (i, v) in rowViews.enumerated() {
            v.alpha = 0
            v.transform = CGAffineTransform(translationX: 0, y: 18).scaledBy(x: 0.94, y: 0.94)
            UIView.animate(withDuration: 0.28,
                           delay: Double(i) * 0.045,
                           usingSpringWithDamping: 0.72,
                           initialSpringVelocity: 0.6,
                           options: [.allowUserInteraction]) {
                v.alpha = 1
                v.transform = .identity
            }
        }
    }

    // MARK: - checkbox handling

    @objc func onCheckTap(_ sender: TapScaleButton) {
        toggleCheck(sender.key)
    }

    @objc func onRowTap(_ g: UITapGestureRecognizer) {
        guard let card = g.view as? LeaveCard else { return }
        toggleCheck(card.leaveId)
    }

    func toggleCheck(_ id: String) {
        let v = !(checks[id] ?? false)
        checks[id] = v
        if let b = checkButtons[id] {
            b.setImage(UIImage(systemName: v ? "checkmark.square.fill" : "square",
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 22, weight: .semibold))?.withRenderingMode(.alwaysTemplate),
                       for: .normal)
        }
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if let v = touch.view, v is UIControl { return false }
        return true
    }

    // MARK: - actions

    @objc func onRefreshTap() {
        refreshLeavesAsync()
    }

    @objc func onLogoutTap() {
        let a = UIAlertController(title: "退出账号", message: "确定退出当前账号吗？", preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "取消", style: .cancel, handler: nil))
        a.addAction(UIAlertAction(title: "退出", style: .default, handler: { _ in self.doLogout() }))
        present(a, animated: true)
    }

    func doLogout() {
        stopMonitor()
        api.auth = nil
        api.clearCookies()
        activePanel = ""
        queryLoading = false
        queryLastCheck = ""
        gateRows = []
        leaves = []
        checks.removeAll()
        checkButtons.removeAll()

        let panels: [GlassView?] = [logPanel, queryPanel, monitorPanel]
        for p in panels {
            p?.layer.removeAllAnimations()
            p?.isHidden = true
            p?.transform = .identity
            p?.alpha = 1
        }
        logToggle?.setTitle("日志 ▲", for: .normal)
        queryToggle?.setTitle("查询 ▲", for: .normal)
        monitorToggle?.setTitle("监控 ▲", for: .normal)
        stackBottom?.constant = -8
        view.layoutIfNeeded()

        navigationController?.setViewControllers([LoginViewController()], animated: true)
        LogCenter.add("已退出账号")
    }
}
