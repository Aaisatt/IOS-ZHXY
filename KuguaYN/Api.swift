import Foundation
import Security

final class Leave {
    var id = ""
    var procInstId = ""
    var leaveType = ""
    var leaveReason = ""
    var leaveStart = ""
    var leaveEnd = ""
    var status = -1
    var statusName = ""
    var createTime = ""
    var allowPassTime = ""
    var allowMinute = ""
    var isOutSchool = ""
}

struct GateRow {
    var leaveId = ""
    var passStart = ""
    var passEnd = ""
    var leaveStart = ""
    var leaveEnd = ""
    var updateTime = ""
    var inSync = false
    var outSync = false
}

struct Resp {
    var code: Int = -1
    var body: String = ""
}

struct ApiError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
    init(_ msg: String) { message = msg }
}

final class Api {
    static let shared = Api()

    let base = "https://yn.gxeqjx.com"
    let gateBase = "http://113.12.66.114:8101"
    let clientId = "c823e984d6504feca652f6b2c60565e2"
    let pubKeyBase64 = "MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQCXjTb6oR8czwHnjnfBJrl8C6DWHzd0Ce49WCxInfjiRh9BYq6twAS2r306zA0pnMPfIiSLYXMt1McnvvaISZ7ZUnEgA5WSLTJBmtOqTcY9f6DRpZQmWg0TtsDmPcJpvLM7Si/8eDD7iANmwWNcpkYBnPqYzM0K+3Kf1qaHLVbskQIDAQAB"

    var auth: String?
    let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 20
        cfg.timeoutIntervalForResource = 40
        cfg.httpShouldSetCookies = true
        cfg.httpCookieAcceptPolicy = .always
        session = URLSession(configuration: cfg)
    }

    // MARK: - low level

    func http(_ method: String,
              _ urlStr: String,
              body: String? = nil,
              contentType: String? = nil,
              headers: [String: String] = [:]) throws -> Resp {
        guard let url = URL(string: urlStr) else { throw ApiError("URL 无效：\(urlStr)") }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        req.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        req.setValue("zh-CN,zh;q=0.9", forHTTPHeaderField: "Accept-Language")
        for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
        if let body = body {
            req.httpBody = body.data(using: .utf8)
            if let ct = contentType { req.setValue(ct, forHTTPHeaderField: "Content-Type") }
        }

        let sem = DispatchSemaphore(value: 0)
        var respBox: Resp?
        var errBox: Error?
        let task = session.dataTask(with: req) { data, response, error in
            defer { sem.signal() }
            if let error = error {
                errBox = error
                return
            }
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            let text = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            respBox = Resp(code: code, body: text)
        }
        task.resume()
        _ = sem.wait(timeout: .now() + 45)
        if let e = errBox { throw e }
        guard let r = respBox else { throw ApiError("请求超时") }
        return r
    }

    func jsonObj(_ s: String) throws -> [String: Any] {
        guard let d = s.data(using: .utf8),
              let o = try JSONSerialization.jsonObject(with: d) as? [String: Any] else {
            throw ApiError("响应不是 JSON 对象")
        }
        return o
    }

    func enc(_ s: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s
    }

    func formEncode(_ pairs: [(String, String)]) -> String {
        pairs.map { enc($0.0) + "=" + enc($0.1) }.joined(separator: "&")
    }

    func vh() -> [String: String] {
        var h: [String: String] = [:]
        if let a = auth, !a.isEmpty { h["Authorization"] = a }
        h["version"] = "V1.0"
        h["x-client-type"] = "wjs-org-web"
        h["x-client-id"] = "wjs-org-web"
        h["x-req-system"] = "WLWYYGKPT_TY_SYSTEM"
        h["x-req-entry"] = "web"
        h["X-Requested-With"] = "XMLHttpRequest"
        return h
    }

    // MARK: - cookies

    func clearCookies() {
        HTTPCookieStorage.shared.removeCookies(since: .distantPast)
        auth = nil
    }

    private func cookieValue(_ name: String) -> String? {
        guard let url = URL(string: base) else { return nil }
        return HTTPCookieStorage.shared.cookies(for: url)?.first(where: { $0.name == name })?.value
    }

    // MARK: - login

    func rsaEncrypt(_ plain: String) throws -> String {
        guard let der = Data(base64Encoded: pubKeyBase64) else { throw ApiError("公钥解析失败") }
        var err: Unmanaged<CFError>?
        let attrs: [CFString: Any] = [
            kSecAttrKeyType: kSecAttrKeyTypeRSA,
            kSecAttrKeyClass: kSecAttrKeyClassPublic
        ]
        guard let key = SecKeyCreateWithData(der as CFData, attrs as CFDictionary, &err) else {
            throw ApiError("公钥创建失败")
        }
        guard let data = plain.data(using: .utf8),
              let encData = SecKeyCreateEncryptedData(key, .rsaEncryptionPKCS1, data as CFData, &err) else {
            throw ApiError("RSA 加密失败")
        }
        return (encData as Data).base64EncodedString()
    }

    func login(un: String, pwd: String) throws -> String {
        clearCookies()

        let capUrl = base + "/identification/captcha?version=V1.0&client=web-platform&type=account&value=" + enc(un)
        let r0 = try http("GET", capUrl)
        let j0 = try jsonObj(r0.body)
        let opsid = str((j0["result"] as? [String: Any])?["opsid"])
        if opsid.isEmpty {
            var m = str(j0["message"])
            if m.isEmpty { m = r0.body }
            throw ApiError("获取登录票据失败：" + m)
        }

        var salt = ""
        for _ in 0..<5 { salt += String(Int.random(in: 0...9)) }
        let up = try rsaEncrypt(salt + pwd)

        let req: [String: Any] = [
            "un": un,
            "up": up,
            "salt": salt,
            "captcha": "",
            "opsid": opsid,
            "thirdCode": "",
            "thirdId": ""
        ]
        let bodyJson = String(data: try JSONSerialization.data(withJSONObject: req), encoding: .utf8) ?? "{}"
        _ = try http("POST",
                     base + "/identification/user-pass?version=V1.0&client=web-platform",
                     body: bodyJson,
                     contentType: "application/json;charset=UTF-8")

        auth = cookieValue("authorization")
        if auth == nil || (auth ?? "").isEmpty {
            throw ApiError("登录失败：未能获取授权 Cookie")
        }

        var name = un
        do {
            let r2 = try http("GET", base + "/portal/api/login/user?version=V1.0", headers: vh())
            let j2 = try jsonObj(r2.body)
            if let rr = j2["result"] as? [String: Any],
               let ps = rr["platformSysUserVO"] as? [String: Any] {
                let n = str(ps["name"])
                if !n.isEmpty { name = n }
            }
        } catch {
            // ignore, fallback to account
        }
        return name
    }

    // MARK: - leave APIs

    func fetchLeaves() throws -> [Leave] {
        let url = base + "/ynedut/studentLeaveManage/queryMyLeavePassPageinfoByUserId.htm"
            + "?where=1&pageNumber=0&pageSize=100&menuId=FW-S-058-M-001&systemId=FW-S-058&version=V1.0"
        let r = try http("GET", url, headers: vh())
        let j = try jsonObj(r.body)
        guard let res = j["result"] as? [String: Any] else {
            let m = str(j["message"])
            if !m.isEmpty { throw ApiError("读取假条失败：" + m) }
            return []
        }
        var out: [Leave] = []
        if let arr = res["content"] as? [[String: Any]] {
            for o in arr {
                let lv = Leave()
                lv.id = str(o["id"])
                lv.procInstId = str(o["procInstId"])
                lv.leaveType = str(o["leaveType"])
                lv.leaveReason = str(o["leaveReason"])
                lv.leaveStart = str(o["leaveStartTime"])
                lv.leaveEnd = str(o["leaveEndTime"])
                lv.status = intVal(o["status"])
                lv.statusName = str(o["statusName"])
                lv.createTime = str(o["createTime"])
                lv.allowPassTime = str(o["allowPassTime"])
                lv.allowMinute = str(o["allowMinute"])
                lv.isOutSchool = str(o["isOutSchool"])
                out.append(lv)
            }
        }
        return out
    }

    func fetchDetail(_ lid: String) throws -> [String: Any] {
        let url = base + "/ynedut/studentLeaveManage/queryMoraleduLeavePassShowById.htm?leavePassId="
            + enc(lid) + "&version=V1.0"
        let r = try http("GET", url, headers: vh())
        let j = try jsonObj(r.body)
        guard let res = j["result"] as? [String: Any], !res.isEmpty else {
            throw ApiError("读取假条详情为空")
        }
        return res
    }

    func verifyLeave(_ lv: Leave, detail d: [String: Any], status: Int) throws -> Resp {
        let pairs: [(String, String)] = [
            ("id", lv.id),
            ("leaveStartTime", str(d["leaveStartTime"])),
            ("leaveEndTime", str(d["leaveEndTime"])),
            ("leaveReason", str(d["leaveReason"])),
            ("dictCode", str(d["leaveTypeCode"])),
            ("isOutSchool", str(d["outSchoolCode"])),
            ("passStartTime", str(d["passStartTime"])),
            ("passEndTime", str(d["passEndTime"])),
            ("stuPlatformSysUserId", str(d["platformSysUserId"])),
            ("stuinfo", str(d["stuName"])),
            ("className", str(d["className"])),
            ("isTakeByParent", str(d["takeByParentCode"])),
            ("status", String(status)),
            ("systemId", "FW-S-058"),
            ("procInstId", lv.procInstId),
            ("isBackSleep", str(d["backSleepCode"])),
            ("leaveDays", str(d["leaveDays"]))
        ]
        return try http("POST",
                        base + "/ynedut/teacherLeaveManage/verifyLeavePassInfoByTeacher.htm",
                        body: formEncode(pairs),
                        contentType: "application/x-www-form-urlencoded; charset=UTF-8",
                        headers: vh())
    }

    func doRecall(_ lv: Leave) throws {
        if lv.status != 3 || lv.procInstId.isEmpty {
            let d = try fetchDetail(lv.id)
            let pid = str(d["procInstId"])
            if !pid.isEmpty { lv.procInstId = pid }
            if lv.status != 3 {
                let rv = try verifyLeave(lv, detail: d, status: 3)
                let jv = try jsonObj(rv.body)
                if intVal(jv["status"]) != 0 {
                    throw ApiError("打回审核中失败：" + str(jv["message"]))
                }
                lv.status = 3
                lv.statusName = "审核中"
            }
        }
        if lv.procInstId.isEmpty { throw ApiError("缺少流程实例号") }

        let pairs: [(String, String)] = [
            ("id", lv.procInstId),
            ("approvalOpinion", "无"),
            ("isEndTask", "False"),
            ("approvalType", "5"),
            ("approvalStatus", "True"),
            ("sendWay", "")
        ]
        let r = try http("POST",
                         base + "/ynedut/commonFlowJs/doProcTask.htm",
                         body: formEncode(pairs),
                         contentType: "application/x-www-form-urlencoded; charset=UTF-8",
                         headers: vh())
        let j = try jsonObj(r.body)
        if intVal(j["status"]) != 0 {
            throw ApiError("追回失败：" + str(j["message"]))
        }
    }

    func deleteLeave(_ lv: Leave) throws {
        let r = try http("POST",
                         base + "/ynedut/studentLeaveManage/deleteLeavePassinfoById.htm?ids="
                         + enc(lv.id) + "&version=V1.0",
                         body: "",
                         contentType: "application/x-www-form-urlencoded; charset=UTF-8",
                         headers: vh())
        let j = try jsonObj(r.body)
        if intVal(j["status"]) != 0 {
            throw ApiError("删除失败：" + str(j["message"]))
        }
    }

    // MARK: - 8101 gate sync (read only)

    func fetch8101Token() throws -> String {
        let body = "grant_type=client_credentials&client_id=" + clientId + "&client_secret=x"
        let r = try http("POST", gateBase + "/uaa/oauth/token",
                         body: body, contentType: "application/x-www-form-urlencoded")
        let j = try jsonObj(r.body)
        let t = str(j["access_token"])
        if t.isEmpty { throw ApiError("8101 token 获取失败：HTTP \(r.code)") }
        return t
    }

    func fetch8101Leaves(token: String, userNumber: String) throws -> String {
        let r = try http("GET",
                         gateBase + "/api/ynedut-gate/leave/list?userNumber=" + enc(userNumber)
                         + "&pageNum=1&pageSize=50",
                         headers: ["Authorization": token])
        if r.code >= 400 { throw ApiError("8101 HTTP \(r.code)") }
        return r.body
    }
}
