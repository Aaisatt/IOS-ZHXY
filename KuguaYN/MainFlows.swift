import UIKit

/// 通过 / 追回 / 闸机同步监控的流程逻辑（对应 Android 版 MainActivity 的 flows 部分）。
extension MainViewController {

    // MARK: - helpers

    func log(_ s: String) { LogCenter.add(s) }
    func toast(_ s: String) { showKuguaToast(s) }

    func kickMonitor() {
        stateLock.lock()
        monitorKick = true
        stateLock.unlock()
    }

    private func takeMonitorKick() -> Bool {
        stateLock.lock()
        let v = monitorKick
        monitorKick = false
        stateLock.unlock()
        return v
    }

    private func peekKick() -> Bool {
        stateLock.lock()
        let v = monitorKick
        stateLock.unlock()
        return v
    }

    /// 在主线程同步执行（可从后台线程调用）。
    private func onMain<T>(_ body: () -> T) -> T {
        if Thread.isMainThread { return body() }
        return DispatchQueue.main.sync(execute: body)
    }

    // MARK: - selection helpers

    private func selectedLeaves() -> [Leave] {
        return leaves.filter { checks[$0.id] ?? false }
    }

    private func setActionBusy(_ busy: Bool) {
        actionBusy = busy
        approveBtn?.isEnabled = !busy
        recoverBtn?.isEnabled = !busy
        approveBtn?.alpha = busy ? 0.55 : 1
        recoverBtn?.alpha = busy ? 0.55 : 1
    }

    private func addSelfApproved(_ id: String) {
        stateLock.lock()
        selfApproved.insert(id)
        stateLock.unlock()
    }

    private func removeSelfApproved(_ id: String) {
        stateLock.lock()
        selfApproved.remove(id)
        stateLock.unlock()
    }

    private func snapshotSelfApproved() -> Set<String> {
        stateLock.lock()
        let s = selfApproved
        stateLock.unlock()
        return s
    }

    func saveSelfApproved() {
        UserDefaults.standard.set(Array(snapshotSelfApproved()), forKey: "selfApproved")
    }

    // MARK: - refresh leaves

    /// 换机 / 重装后恢复「自批」标记：仅看 7 天内、已通过（status==1）且未记录的假条，
    /// 逐个查审批轨迹，轨迹全部为「申请 + 提交」（无班主任审批记录）的判为自批。
    private func recoverSelfApproved(_ all: [Leave]) -> [String] {
        var found: [String] = []
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd HH:mm:ss"
        fmt.locale = Locale(identifier: "zh_CN")
        let cutoff = Date().addingTimeInterval(-7 * 24 * 3600)
        let known = snapshotSelfApproved()
        var cands: [Leave] = []
        for lv in all {
            if lv.status != 1 { continue }
            if known.contains(lv.id) { continue }
            if lv.procInstId.isEmpty { continue }
            guard let d = fmt.date(from: lv.createTime) else { continue }
            if d < cutoff { continue }
            cands.append(lv)
        }
        cands.sort { $0.createTime > $1.createTime }
        for lv in cands.prefix(10) {
            if api.isSelfApprovedFlow(lv) {
                found.append(lv.id)
            }
        }
        return found
    }

    func refreshLeavesAsync() {
        DispatchQueue.global().async { [weak self] in
            guard let self = self else { return }
            do {
                let all = try self.api.fetchLeaves()
                let approvedSet = self.snapshotSelfApproved()
                var show: [Leave] = []
                for lv in all where lv.status == 3 || approvedSet.contains(lv.id) {
                    show.append(lv)
                }
                show.sort { $0.createTime > $1.createTime }
                let n = show.count
                self.onMain {
                    self.leaves = show
                    self.renderList()
                    self.log("已刷新：显示 \(n) 条（待审核 / 自批）")
                }
                let recovered = self.recoverSelfApproved(all)
                if !recovered.isEmpty {
                    self.onMain {
                        for id in recovered { self.addSelfApproved(id) }
                        self.saveSelfApproved()
                        self.log("换机恢复：检测到 \(recovered.count) 条自批假条，已加入列表")
                        let set2 = self.snapshotSelfApproved()
                        var show2: [Leave] = []
                        for lv in all where lv.status == 3 || set2.contains(lv.id) {
                            show2.append(lv)
                        }
                        show2.sort { $0.createTime > $1.createTime }
                        self.leaves = show2
                        self.renderList()
                    }
                }
            } catch {
                let msg = error.localizedDescription
                self.onMain { self.log("刷新失败：" + msg) }
            }
        }
    }

    // MARK: - approve

    @objc func onApproveClick() {
        if actionBusy { return }
        let sel = selectedLeaves()
        if sel.isEmpty {
            toast("请先勾选待审核的假条")
            return
        }
        var todo: [Leave] = []
        for lv in sel {
            if lv.status == 3 {
                todo.append(lv)
            } else {
                log("跳过非审核中假条：\(lv.leaveReason)（\(lv.statusName)）")
            }
        }
        if todo.isEmpty {
            toast("没有可修改的待审核假条")
            return
        }

        setActionBusy(true)
        let gen = sessionGen
        onMain { self.showActionLoading("正在通过 \(todo.count) 条假条…") }
        log("开始把 \(todo.count) 条假条改为通过")

        DispatchQueue.global().async { [weak self] in
            guard let self = self else { return }
            var approved: [Leave] = []
            for lv in todo {
                do {
                    let d = try self.api.fetchDetail(lv.id)
                    let pid = str(d["procInstId"])
                    if !pid.isEmpty { lv.procInstId = pid }
                    let r = try self.api.verifyLeave(lv, detail: d, status: 1)
                    let j = try self.api.jsonObj(r.body)
                    if intVal(j["status"]) != 0 {
                        self.log("通过失败[\(lv.leaveReason)]：" + str(j["message"]))
                        continue
                    }
                    lv.status = 1
                    lv.statusName = "通过"
                    self.addSelfApproved(lv.id)
                    self.saveSelfApproved()
                    approved.append(lv)
                    self.log("已改为通过（自批）：\(lv.leaveType) · \(lv.leaveReason)  \(lv.leaveStart) ~ \(lv.leaveEnd)")
                } catch {
                    self.log("通过异常[\(lv.leaveReason)]：" + error.localizedDescription)
                }
            }

            let ok = approved.count
            self.onMain {
                guard gen == self.sessionGen else { return }
                self.renderList()
                self.setActionBusy(false)
                self.dismissActionLoading {
                    if ok > 0 {
                        self.showSuccessPopup(title: "操作成功", detail: "已通过 \(ok) 条\n开始监控闸机同步")
                    } else {
                        self.toast("操作失败，详见日志")
                    }
                }
            }
            if ok > 0 {
                self.onMain {
                    guard gen == self.sessionGen else { return }
                    for lv in approved { self.addSyncTarget(lv) }
                }
                self.sendNotification(title: "假条已通过", body: "已自批 \(ok) 条，正在监控闸机同步")
                self.refreshLeavesAsync()
            }
        }
    }

    // MARK: - recall

    @objc func onRecallClick() {
        if actionBusy { return }
        let sel = selectedLeaves()
        if sel.isEmpty {
            toast("请先勾选要追回的假条")
            return
        }
        let todo = sel
        setActionBusy(true)
        let gen = sessionGen
        onMain { self.showActionLoading("正在追回并删除 \(todo.count) 条假条…") }
        log("开始追回 \(todo.count) 条假条（理由：无）")

        DispatchQueue.global().async { [weak self] in
            guard let self = self else { return }
            var recalled = 0
            var deleted = 0
            var removedIds: [String] = []
            for lv in todo {
                do {
                    try self.api.doRecall(lv)
                    lv.status = 4
                    lv.statusName = "返回修改"
                    recalled += 1
                    self.log("追回成功：\(lv.leaveType) · \(lv.leaveReason)")
                } catch {
                    self.log("追回失败[\(lv.leaveReason)]：" + error.localizedDescription)
                    continue
                }
                do {
                    try self.api.deleteLeave(lv)
                    deleted += 1
                    self.log("追回后已删除假条：\(lv.leaveType) · \(lv.leaveReason)")
                    self.removeSelfApproved(lv.id)
                    self.saveSelfApproved()
                    removedIds.append(lv.id)
                } catch {
                    self.log("删除失败[\(lv.leaveReason)]：" + error.localizedDescription)
                }
            }

            let fRecalled = recalled
            let fDeleted = deleted
            self.onMain {
                guard gen == self.sessionGen else { return }
                if !removedIds.isEmpty {
                    self.leaves.removeAll { removedIds.contains($0.id) }
                    for id in removedIds {
                        self.syncTargets.removeValue(forKey: id)
                        self.monitorState.removeValue(forKey: id)
                    }
                }
                self.renderList()
                self.renderMonitorPanel()
                self.setActionBusy(false)
                self.dismissActionLoading {
                    if fRecalled > 0 {
                        let detail: String
                        if fDeleted == fRecalled {
                            detail = "假条已追回并删除 \(fDeleted) 条\n追回理由：无"
                        } else {
                            detail = "已追回 \(fRecalled) 条，其中删除 \(fDeleted) 条\n追回理由：无"
                        }
                        self.showSuccessPopup(title: "操作成功", detail: detail)
                    } else {
                        self.toast("操作失败，详见日志")
                    }
                }
            }
        }
    }

    // MARK: - 8101 sync monitor

    private func normMin(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.count > 16 ? String(t.prefix(16)) : t
    }

    func addSyncTarget(_ lv: Leave) {
        let copy = Leave()
        copy.id = lv.id
        copy.leaveType = lv.leaveType
        copy.leaveReason = lv.leaveReason
        copy.leaveStart = lv.leaveStart
        copy.leaveEnd = lv.leaveEnd
        syncTargets[lv.id] = copy
        monitorState[lv.id] = "new"
        monitorLastCheck = ""
        startMonitor()
        renderMonitorPanel()
    }

    func startMonitor() {
        if let t = monitorThread, t.isExecuting {
            monitorRun = true
            return
        }
        monitorRun = true
        let t = Thread { [weak self] in self?.monitorLoop() }
        t.name = "kugua-sync-monitor"
        t.qualityOfService = .utility
        monitorThread = t
        t.start()
    }

    func stopMonitor() {
        monitorRun = false
        monitorThread?.cancel()
        monitorThread = nil
        syncTargets.removeAll()
        monitorState.removeAll()
        monitorLastCheck = ""
        monitorToken = nil
        monitorTokenAt = .distantPast
        if Thread.isMainThread {
            renderMonitorPanel()
        } else {
            DispatchQueue.main.async { [weak self] in self?.renderMonitorPanel() }
        }
    }

    func monitorLoop() {
        var round = 0
        while monitorRun {
            autoreleasepool {
                do {
                    let snap: (targets: [Leave], run: Bool) = onMain {
                        let targets = Array(self.syncTargets.values)
                        let states = self.monitorState
                        let kick = self.takeMonitorKick()
                        let pending = targets.contains { states[$0.id] != "synced" }
                        return (targets, !targets.isEmpty && (pending || kick))
                    }
                    if snap.run {
                        round += 1
                        if monitorToken == nil || Date().timeIntervalSince(monitorTokenAt) > 30 * 60 {
                            monitorToken = try api.fetch8101Token()
                            monitorTokenAt = Date()
                        }
                        let body = try api.fetch8101Leaves(token: monitorToken ?? "", userNumber: un)
                        let j = try api.jsonObj(body)
                        let data = j["data"] as? [String: Any]
                        let arr = (data?["list"] as? [[String: Any]]) ?? []

                        for lv in snap.targets {
                            var state = "absent"
                            var row: [String: Any]?
                            for o in arr where str(o["leaveId"]) == lv.id {
                                row = o
                                break
                            }
                            var ps = ""
                            var pe = ""
                            if let r = row {
                                ps = str(r["passStartTime"])
                                pe = str(r["passEndTime"])
                                if ps.isEmpty || pe.isEmpty {
                                    state = "present_no_time"
                                } else if normMin(ps) == normMin(lv.leaveStart) && normMin(pe) == normMin(lv.leaveEnd) {
                                    state = "synced"
                                } else {
                                    state = "present_mismatch"
                                }
                            }

                            let changed: Bool = onMain {
                                let prev = self.monitorState[lv.id]
                                if prev != state {
                                    self.monitorState[lv.id] = state
                                    return true
                                }
                                return false
                            }
                            guard changed else { continue }

                            switch state {
                            case "absent":
                                log("同步监控[\(lv.leaveReason)]：8101 尚未出现该假条")
                            case "present_no_time":
                                log("同步监控[\(lv.leaveReason)]：已出现，等待放行时间")
                            case "present_mismatch":
                                log("同步监控[\(lv.leaveReason)]：已出现但放行时间不一致")
                            default:
                                log("同步监控[\(lv.leaveReason)]：放行时间已同步 \(ps) ~ \(pe) → 可以出校")
                                DispatchQueue.main.async { [weak self] in
                                    guard let self = self else { return }
                                    self.toast("可以出校：假条已同步至闸机")
                                    self.sendNotification(title: "可以出校", body: "假条放行时间已同步：\(ps) ~ \(pe)")
                                    self.showAlert(title: "可以出校",
                                                   message: "闸机放行时间已同步：\n\(ps)\n~\n\(pe)\n\n现在可以出校。")
                                }
                            }
                        }

                        lastMonitorErr = nil
                        let stamp = nowTime()
                        onMain {
                            self.monitorLastCheck = stamp
                            self.renderMonitorPanel()
                        }
                        if round % 20 == 0 {
                            log("同步监控进行中（第 \(round) 轮）")
                        }
                    }
                } catch {
                    let msg = error.localizedDescription
                    if msg != lastMonitorErr {
                        lastMonitorErr = msg
                        log("同步监控异常：" + msg)
                    }
                    if msg.contains("401") || msg.contains("token") {
                        monitorToken = nil
                    }
                }
            }

            var i = 0
            while i < 150 && monitorRun {
                if peekKick() { break }
                Thread.sleep(forTimeInterval: 0.1)
                i += 1
            }
        }
    }
}
