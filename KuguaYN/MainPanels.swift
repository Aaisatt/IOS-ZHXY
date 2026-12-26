import UIKit
import UserNotifications

extension MainViewController {

    func nowTime() -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: Date())
    }

    // MARK: - panel shells

    func makePanelShell() -> GlassView {
        let p = GlassView(radius: 18,
                          c1: UIColor(hex: 0xE60E1B13),
                          c2: UIColor(hex: 0xD90E1B13),
                          stroke: UIColor.white.withAlphaComponent(0.33),
                          blurStyle: .systemUltraThinMaterialDark)
        p.translatesAutoresizingMaskIntoConstraints = false
        p.isHidden = true
        p.alpha = 0
        view.addSubview(p)
        NSLayoutConstraint.activate([
            p.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            p.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            p.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8),
            p.heightAnchor.constraint(equalToConstant: panelHeight)
        ])
        return p
    }

    func makeDarkMiniButton(_ title: String) -> GlassButton {
        return GlassButton(title: title, fontSize: 12, bold: true, radius: 10,
                           c1: UIColor.white.withAlphaComponent(0.20),
                           c2: UIColor.white.withAlphaComponent(0.10),
                           stroke: UIColor.white.withAlphaComponent(0.40),
                           titleColor: UIColor(hex: 0xE4FFEC),
                           blurStyle: .systemUltraThinMaterialDark)
    }

    func buildPanels() {
        buildLogPanelUI()
        buildQueryPanelUI()
        buildMonitorPanelUI()
        logLabel.text = LogCenter.text
    }

    private func buildLogPanelUI() {
        logPanel = makePanelShell()
        logScroll.translatesAutoresizingMaskIntoConstraints = false
        logScroll.showsVerticalScrollIndicator = false
        logPanel.addSubview(logScroll)
        NSLayoutConstraint.activate([
            logScroll.topAnchor.constraint(equalTo: logPanel.topAnchor, constant: 6),
            logScroll.leadingAnchor.constraint(equalTo: logPanel.leadingAnchor),
            logScroll.trailingAnchor.constraint(equalTo: logPanel.trailingAnchor),
            logScroll.bottomAnchor.constraint(equalTo: logPanel.bottomAnchor, constant: -4)
        ])
        logLabel.numberOfLines = 0
        logLabel.font = UIFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        logLabel.textColor = UIColor(hex: 0xE4FFEC)
        logLabel.lineBreakMode = .byCharWrapping
        logLabel.translatesAutoresizingMaskIntoConstraints = false
        logScroll.addSubview(logLabel)
        NSLayoutConstraint.activate([
            logLabel.topAnchor.constraint(equalTo: logScroll.contentLayoutGuide.topAnchor, constant: 8),
            logLabel.leadingAnchor.constraint(equalTo: logScroll.contentLayoutGuide.leadingAnchor, constant: 12),
            logLabel.trailingAnchor.constraint(equalTo: logScroll.contentLayoutGuide.trailingAnchor, constant: -12),
            logLabel.bottomAnchor.constraint(equalTo: logScroll.contentLayoutGuide.bottomAnchor, constant: -8),
            logLabel.widthAnchor.constraint(equalTo: logScroll.frameLayoutGuide.widthAnchor, constant: -24)
        ])
    }

    private func buildQueryPanelUI() {
        queryPanel = makePanelShell()
        queryTitle = makeLabel("闸机同步查询 · 只读", size: 12, weight: .bold, color: UIColor(hex: 0xB7FFD2))
        queryTitle.setContentHuggingPriority(.defaultLow, for: .horizontal)
        queryTitle.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let qr = makeDarkMiniButton("刷新 ⟳")
        qr.translatesAutoresizingMaskIntoConstraints = false
        qr.widthAnchor.constraint(equalToConstant: 74).isActive = true
        qr.heightAnchor.constraint(equalToConstant: 26).isActive = true
        qr.addTarget(self, action: #selector(onQueryRefreshTap), for: .touchUpInside)

        let head = UIStackView(arrangedSubviews: [queryTitle, qr])
        head.axis = .horizontal
        head.alignment = .center
        head.spacing = 8
        head.translatesAutoresizingMaskIntoConstraints = false
        queryPanel.addSubview(head)

        queryScroll.translatesAutoresizingMaskIntoConstraints = false
        queryScroll.showsVerticalScrollIndicator = false
        queryPanel.addSubview(queryScroll)

        queryStack.axis = .vertical
        queryStack.spacing = 6
        queryStack.translatesAutoresizingMaskIntoConstraints = false
        queryScroll.addSubview(queryStack)

        NSLayoutConstraint.activate([
            head.topAnchor.constraint(equalTo: queryPanel.topAnchor, constant: 10),
            head.leadingAnchor.constraint(equalTo: queryPanel.leadingAnchor, constant: 12),
            head.trailingAnchor.constraint(equalTo: queryPanel.trailingAnchor, constant: -10),
            queryScroll.topAnchor.constraint(equalTo: head.bottomAnchor, constant: 6),
            queryScroll.leadingAnchor.constraint(equalTo: queryPanel.leadingAnchor),
            queryScroll.trailingAnchor.constraint(equalTo: queryPanel.trailingAnchor),
            queryScroll.bottomAnchor.constraint(equalTo: queryPanel.bottomAnchor, constant: -6),
            queryStack.topAnchor.constraint(equalTo: queryScroll.contentLayoutGuide.topAnchor),
            queryStack.leadingAnchor.constraint(equalTo: queryScroll.contentLayoutGuide.leadingAnchor, constant: 10),
            queryStack.trailingAnchor.constraint(equalTo: queryScroll.contentLayoutGuide.trailingAnchor, constant: -10),
            queryStack.bottomAnchor.constraint(equalTo: queryScroll.contentLayoutGuide.bottomAnchor),
            queryStack.widthAnchor.constraint(equalTo: queryScroll.frameLayoutGuide.widthAnchor, constant: -20)
        ])
        renderQueryPanel()
    }

    private func buildMonitorPanelUI() {
        monitorPanel = makePanelShell()
        monitorTitle = makeLabel("同步监控 · 暂无监控目标", size: 12, weight: .bold, color: UIColor(hex: 0xB7FFD2))
        monitorTitle.setContentHuggingPriority(.defaultLow, for: .horizontal)
        monitorTitle.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let mr = makeDarkMiniButton("刷新 ⟳")
        mr.translatesAutoresizingMaskIntoConstraints = false
        mr.widthAnchor.constraint(equalToConstant: 74).isActive = true
        mr.heightAnchor.constraint(equalToConstant: 26).isActive = true
        mr.addTarget(self, action: #selector(onMonitorRefreshTap), for: .touchUpInside)

        let head = UIStackView(arrangedSubviews: [monitorTitle, mr])
        head.axis = .horizontal
        head.alignment = .center
        head.spacing = 8
        head.translatesAutoresizingMaskIntoConstraints = false
        monitorPanel.addSubview(head)

        monitorScroll.translatesAutoresizingMaskIntoConstraints = false
        monitorScroll.showsVerticalScrollIndicator = false
        monitorPanel.addSubview(monitorScroll)

        monitorStack.axis = .vertical
        monitorStack.spacing = 4
        monitorStack.translatesAutoresizingMaskIntoConstraints = false
        monitorScroll.addSubview(monitorStack)

        NSLayoutConstraint.activate([
            head.topAnchor.constraint(equalTo: monitorPanel.topAnchor, constant: 10),
            head.leadingAnchor.constraint(equalTo: monitorPanel.leadingAnchor, constant: 12),
            head.trailingAnchor.constraint(equalTo: monitorPanel.trailingAnchor, constant: -10),
            monitorScroll.topAnchor.constraint(equalTo: head.bottomAnchor, constant: 6),
            monitorScroll.leadingAnchor.constraint(equalTo: monitorPanel.leadingAnchor),
            monitorScroll.trailingAnchor.constraint(equalTo: monitorPanel.trailingAnchor),
            monitorScroll.bottomAnchor.constraint(equalTo: monitorPanel.bottomAnchor, constant: -6),
            monitorStack.topAnchor.constraint(equalTo: monitorScroll.contentLayoutGuide.topAnchor),
            monitorStack.leadingAnchor.constraint(equalTo: monitorScroll.contentLayoutGuide.leadingAnchor, constant: 10),
            monitorStack.trailingAnchor.constraint(equalTo: monitorScroll.contentLayoutGuide.trailingAnchor, constant: -10),
            monitorStack.bottomAnchor.constraint(equalTo: monitorScroll.contentLayoutGuide.bottomAnchor),
            monitorStack.widthAnchor.constraint(equalTo: monitorScroll.frameLayoutGuide.widthAnchor, constant: -20)
        ])
        renderMonitorPanel()
    }

    // MARK: - state helpers

    func stateColor(_ st: String) -> UIColor {
        switch st {
        case "synced": return UIColor(hex: 0x7CFFAF)
        case "present_mismatch": return UIColor(hex: 0xFFA86B)
        case "present_no_time", "absent": return UIColor(hex: 0xFFD479)
        default: return UIColor(hex: 0x9FD0B4)
        }
    }

    func statePct(_ st: String) -> Int {
        switch st {
        case "synced": return 100
        case "present_mismatch": return 75
        case "present_no_time": return 55
        case "absent": return 30
        default: return 12
        }
    }

    func stateLabel(_ st: String) -> String {
        switch st {
        case "synced": return "已同步 · 可以出校 ✓"
        case "present_mismatch": return "已出现 · 放行时间不一致"
        case "present_no_time": return "已出现 · 等待放行时间"
        case "absent": return "等待同步到 8101 闸机平台"
        default: return "已提交 · 准备同步"
        }
    }

    // MARK: - render monitor

    func renderMonitorPanel() {
        guard monitorStack != nil else { return }
        monitorStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        stateLock.lock()
        let list = Array(syncTargets.values).sorted { $0.leaveStart < $1.leaveStart }
        let done = list.filter { monitorState[$0.id] == "synced" }.count
        stateLock.unlock()

        let total = list.count
        if total == 0 {
            monitorTitle?.text = "同步监控 · 暂无监控目标"
        } else {
            let tail = monitorLastCheck.isEmpty ? "" : " · 最近检查 " + monitorLastCheck
            monitorTitle?.text = "同步监控 · 已同步 \(done)/\(total) · 每15秒检查\(tail)"
        }

        if list.isEmpty {
            let l = makeLabel("勾选待审核假条并点击「通 过」\n通过后会在这里显示闸机同步进度", size: 11, color: UIColor(hex: 0x9FD0B4), lines: 0)
            let holder = UIView()
            l.translatesAutoresizingMaskIntoConstraints = false
            holder.addSubview(l)
            NSLayoutConstraint.activate([
                l.topAnchor.constraint(equalTo: holder.topAnchor, constant: 10),
                l.bottomAnchor.constraint(equalTo: holder.bottomAnchor, constant: -6),
                l.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 4),
                l.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -4)
            ])
            monitorStack.addArrangedSubview(holder)
            return
        }

        for lv in list {
            stateLock.lock()
            let st = monitorState[lv.id] ?? "new"
            stateLock.unlock()
            let color = stateColor(st)

            let row = UIStackView()
            row.axis = .vertical
            row.spacing = 3
            row.isLayoutMarginsRelativeArrangement = true
            row.layoutMargins = UIEdgeInsets(top: 6, left: 4, bottom: 4, right: 4)

            let head = UIStackView()
            head.axis = .horizontal
            head.alignment = .center
            head.spacing = 4

            let dot = makeLabel("●", size: 11, color: color)
            dot.setContentHuggingPriority(.required, for: .horizontal)
            dot.setContentCompressionResistancePriority(.required, for: .horizontal)

            let nameText = (lv.leaveType.isEmpty ? "请假" : lv.leaveType) + " · " + lv.leaveReason
            let nm = makeLabel(nameText, size: 12, weight: .bold, color: UIColor(hex: 0xE4FFEC))
            nm.lineBreakMode = .byTruncatingTail
            nm.setContentHuggingPriority(.defaultLow, for: .horizontal)
            nm.setContentCompressionResistancePriority(UILayoutPriority(250), for: .horizontal)

            let stTxt = makeLabel(stateLabel(st), size: 10, color: color)
            stTxt.setContentHuggingPriority(.required, for: .horizontal)
            stTxt.setContentCompressionResistancePriority(.required, for: .horizontal)

            head.addArrangedSubview(dot)
            head.addArrangedSubview(nm)
            head.addArrangedSubview(stTxt)
            row.addArrangedSubview(head)

            let pb = ThinProgressView()
            pb.translatesAutoresizingMaskIntoConstraints = false
            pb.heightAnchor.constraint(equalToConstant: 8).isActive = true
            pb.setProgress(CGFloat(statePct(st)) / 100.0, color: color)
            row.addArrangedSubview(pb)

            let tm = makeLabel(lv.leaveStart + "  ~  " + lv.leaveEnd, size: 10, color: UIColor(hex: 0x8FBFA2))
            row.addArrangedSubview(tm)

            monitorStack.addArrangedSubview(row)
        }
    }

    // MARK: - render query

    func renderQueryPanel() {
        guard queryStack != nil else { return }
        queryStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        if gateRows.isEmpty {
            let tail = queryLastCheck.isEmpty ? "" : " · 最近 " + queryLastCheck
            queryTitle?.text = "闸机同步查询 · 只读" + tail
        } else {
            let tail = queryLastCheck.isEmpty ? "" : " · 最近 " + queryLastCheck
            queryTitle?.text = "闸机同步查询 · 共 \(gateRows.count) 条" + tail
        }

        if gateRows.isEmpty {
            let l = makeLabel("暂无 8101 同步记录\n点「查询」或面板内「刷新 ⟳」重新读取（只读，不会修改任何数据）", size: 11, color: UIColor(hex: 0x9FD0B4), lines: 0)
            let holder = UIView()
            l.translatesAutoresizingMaskIntoConstraints = false
            holder.addSubview(l)
            NSLayoutConstraint.activate([
                l.topAnchor.constraint(equalTo: holder.topAnchor, constant: 14),
                l.bottomAnchor.constraint(equalTo: holder.bottomAnchor, constant: -4),
                l.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 4),
                l.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -4)
            ])
            queryStack.addArrangedSubview(holder)
            return
        }

        for gr in gateRows {
            let wrap = GlassView(radius: 12,
                                 c1: UIColor.white.withAlphaComponent(0.10),
                                 c2: UIColor.white.withAlphaComponent(0.05),
                                 stroke: UIColor.white.withAlphaComponent(0.18),
                                 blurStyle: .systemUltraThinMaterialDark)
            let col = UIStackView()
            col.axis = .vertical
            col.spacing = 2
            col.isLayoutMarginsRelativeArrangement = true
            col.layoutMargins = UIEdgeInsets(top: 6, left: 8, bottom: 6, right: 8)
            col.translatesAutoresizingMaskIntoConstraints = false
            wrap.addSubview(col)
            NSLayoutConstraint.activate([
                col.leadingAnchor.constraint(equalTo: wrap.leadingAnchor),
                col.trailingAnchor.constraint(equalTo: wrap.trailingAnchor),
                col.topAnchor.constraint(equalTo: wrap.topAnchor),
                col.bottomAnchor.constraint(equalTo: wrap.bottomAnchor)
            ])

            let l1 = makeLabel("放行窗口：" + (gr.passStart.isEmpty ? "尚未生成" : gr.passStart + " ~ " + gr.passEnd),
                               size: 12, color: UIColor(hex: 0xE4FFEC), lines: 0)
            col.addArrangedSubview(l1)

            let l2text = "请假 " + gr.leaveStart + " ~ " + gr.leaveEnd
                + (selfApproved.contains(gr.leaveId) ? " · 自批" : "")
            let l2 = makeLabel(l2text, size: 10, color: UIColor(hex: 0x8FBFA2), lines: 0)
            col.addArrangedSubview(l2)

            let l3text = "假条ID " + gr.leaveId + " · 更新 " + gr.updateTime
                + " · 进校" + (gr.inSync ? "已同步" : "未同步")
                + " / 出校" + (gr.outSync ? "已同步" : "未同步")
            let l3 = makeLabel(l3text, size: 10, color: UIColor(hex: 0x8FBFA2), lines: 0)
            col.addArrangedSubview(l3)

            queryStack.addArrangedSubview(wrap)
        }
    }

    // MARK: - query load

    func loadGateQueryAsync() {
        if queryLoading { return }
        queryLoading = true
        queryTitle?.text = "闸机同步查询 · 查询中…"
        let userNumber = un
        DispatchQueue.global().async { [weak self] in
            guard let self = self else { return }
            do {
                let tok = try self.api.fetch8101Token()
                let body = try self.api.fetch8101Leaves(token: tok, userNumber: userNumber)
                let j = try self.api.jsonObj(body)
                let data = j["data"] as? [String: Any]
                let arr = (data?["list"] as? [[String: Any]]) ?? []
                var rows: [GateRow] = []
                for o in arr {
                    var gr = GateRow()
                    gr.leaveId = str(o["leaveId"])
                    gr.passStart = str(o["passStartTime"])
                    gr.passEnd = str(o["passEndTime"])
                    gr.leaveStart = str(o["leaveStartTime"])
                    gr.leaveEnd = str(o["leaveEndTime"])
                    gr.updateTime = str(o["updateTime"])
                    gr.inSync = str(o["inSync"]).uppercased() == "SYNC"
                    gr.outSync = str(o["outSync"]).uppercased() == "SYNC"
                    rows.append(gr)
                }
                DispatchQueue.main.async {
                    self.queryLoading = false
                    self.gateRows = rows
                    self.queryLastCheck = self.nowTime()
                    self.renderQueryPanel()
                    LogCenter.add("闸机同步查询：8101 返回 \(rows.count) 条记录（只读）")
                }
            } catch {
                DispatchQueue.main.async {
                    self.queryLoading = false
                    self.gateRows = []
                    self.queryLastCheck = ""
                    self.renderQueryPanel()
                    self.queryTitle?.text = "闸机同步查询 · 查询失败"
                    LogCenter.add("闸机同步查询失败：" + error.localizedDescription)
                }
            }
        }
    }

    // MARK: - panel toggles (state machine, rapid-tap safe)

    @objc func toggleLogPanel() {
        setActivePanel(activePanel == "log" ? "" : "log")
    }

    @objc func toggleQueryPanel() {
        setActivePanel(activePanel == "query" ? "" : "query")
    }

    @objc func toggleMonitorPanel() {
        setActivePanel(activePanel == "monitor" ? "" : "monitor")
    }

    @objc func onQueryRefreshTap() {
        loadGateQueryAsync()
    }

    @objc func onMonitorRefreshTap() {
        kickMonitor()
        if !monitorRun { startMonitor() }
        LogCenter.add("手动刷新闸机同步状态")
        renderMonitorPanel()
    }

    func setActivePanel(_ target: String) {
        activePanel = target
        let logOn = target == "log"
        let queryOn = target == "query"
        let monitorOn = target == "monitor"
        if monitorOn { renderMonitorPanel() }
        if queryOn {
            renderQueryPanel()
            loadGateQueryAsync()
        }
        applyPanel(logPanel, toggle: logToggle, label: "日志", key: "log", show: logOn)
        applyPanel(queryPanel, toggle: queryToggle, label: "查询", key: "query", show: queryOn)
        applyPanel(monitorPanel, toggle: monitorToggle, label: "监控", key: "monitor", show: monitorOn)

        let anyOn = logOn || queryOn || monitorOn
        stackBottom?.constant = anyOn ? -(panelHeight + 20) : -8
        UIView.animate(withDuration: 0.24, delay: 0, options: [.curveEaseInOut, .allowUserInteraction]) {
            self.view.layoutIfNeeded()
        }
    }

    func applyPanel(_ panel: GlassView?, toggle: UIButton?, label: String, key: String, show: Bool) {
        guard let panel = panel else { return }
        toggle?.setTitle(label + (show ? " ▼" : " ▲"), for: .normal)
        if show {
            panel.isHidden = false
            UIView.animate(withDuration: 0.24, delay: 0,
                           options: [.curveEaseOut, .beginFromCurrentState, .allowUserInteraction]) {
                panel.transform = .identity
                panel.alpha = 1
            }
        } else {
            if panel.isHidden { return }
            UIView.animate(withDuration: 0.18, delay: 0,
                           options: [.curveEaseIn, .beginFromCurrentState, .allowUserInteraction],
                           animations: {
                panel.transform = CGAffineTransform(translationX: 0, y: self.panelHeight + 10)
                panel.alpha = 0
            }, completion: { _ in
                if self.activePanel != key {
                    panel.isHidden = true
                    panel.transform = .identity
                    panel.alpha = 1
                }
            })
        }
    }

    // MARK: - log observer

    @objc func onLogChanged(_ n: Notification) {
        if let t = n.object as? String {
            logLabel.text = t
        }
        scrollLogToBottom()
    }

    func scrollLogToBottom() {
        view.layoutIfNeeded()
        let maxY = max(0, logScroll.contentSize.height - logScroll.bounds.height)
        if maxY > 0 {
            logScroll.setContentOffset(CGPoint(x: 0, y: maxY), animated: false)
        }
    }

    // MARK: - success popup

    func showSuccessPopup(title: String, detail: String) {
        if popupOverlay != nil { return }
        let overlay = UIView()
        overlay.backgroundColor = UIColor(white: 0, alpha: 0.4)
        overlay.translatesAutoresizingMaskIntoConstraints = false
        overlay.alpha = 0
        view.addSubview(overlay)
        NSLayoutConstraint.activate([
            overlay.topAnchor.constraint(equalTo: view.topAnchor),
            overlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            overlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlay.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        let box = GlassView(radius: 22,
                            c1: UIColor(hex: 0xF2FFFFFF),
                            c2: UIColor(hex: 0xD9FFFFFF),
                            stroke: UIColor(hex: 0xCCFFFFFF),
                            blurStyle: .systemUltraThinMaterialLight)
        box.translatesAutoresizingMaskIntoConstraints = false
        overlay.addSubview(box)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        let dot = UILabel()
        dot.text = "✓"
        dot.font = UIFont.boldSystemFont(ofSize: 26)
        dot.textColor = .white
        dot.textAlignment = .center
        dot.backgroundColor = UIColor(hex: 0x2E8B57)
        dot.layer.cornerRadius = 27
        dot.layer.masksToBounds = true
        dot.translatesAutoresizingMaskIntoConstraints = false
        dot.widthAnchor.constraint(equalToConstant: 54).isActive = true
        dot.heightAnchor.constraint(equalToConstant: 54).isActive = true
        stack.addArrangedSubview(dot)

        let tt = makeLabel(title, size: 17, weight: .bold, color: UIColor(hex: 0x153B26))
        stack.setCustomSpacing(10, after: dot)
        stack.addArrangedSubview(tt)

        let dd = makeLabel(detail, size: 13, color: UIColor(hex: 0x3F6B53), lines: 0)
        dd.textAlignment = .center
        stack.setCustomSpacing(6, after: tt)
        stack.addArrangedSubview(dd)

        box.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: box.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -22),
            stack.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 26),
            stack.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -26),
            box.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
            box.centerYAnchor.constraint(equalTo: overlay.centerYAnchor),
            box.widthAnchor.constraint(lessThanOrEqualToConstant: 300)
        ])

        box.alpha = 0
        box.transform = CGAffineTransform(scaleX: 0.82, y: 0.82)
        popupOverlay = overlay
        popupBox = box

        overlay.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(onPopupTap)))

        UIView.animate(withDuration: 0.2) { overlay.alpha = 1 }
        UIView.animate(withDuration: 0.34, delay: 0, usingSpringWithDamping: 0.55,
                       initialSpringVelocity: 0.8, options: []) {
            box.alpha = 1
            box.transform = .identity
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { [weak self] in
            self?.dismissSuccessPopup(overlay, box)
        }
    }

    @objc func onPopupTap() {
        if let o = popupOverlay, let b = popupBox {
            dismissSuccessPopup(o, b)
        }
    }

    func dismissSuccessPopup(_ overlay: UIView, _ box: UIView) {
        guard overlay.superview != nil else { return }
        UIView.animate(withDuration: 0.18, animations: {
            overlay.alpha = 0
            box.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
            box.alpha = 0
        }, completion: { _ in
            overlay.removeFromSuperview()
            if self.popupOverlay === overlay {
                self.popupOverlay = nil
                self.popupBox = nil
            }
        })
    }

    // MARK: - notifications & alerts

    func requestNotifPermissionIfNeeded() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                LogCenter.add(granted ? "通知权限已授予" : "通知权限被拒绝，可在系统设置中开启")
            }
        }
        LogCenter.add("已向用户请求通知权限")
    }

    func sendNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        let req = UNNotificationRequest(identifier: "kugua-" + UUID().uuidString,
                                        content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req) { [weak self] error in
            if let e = error {
                DispatchQueue.main.async {
                    LogCenter.add("发送通知失败：" + e.localizedDescription)
                }
            }
        }
    }

    func showAlert(title: String, message: String) {
        DispatchQueue.main.async {
            let a = UIAlertController(title: title, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "确定", style: .default, handler: nil))
            self.present(a, animated: true)
        }
    }
}
