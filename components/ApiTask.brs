sub init()
    m.top.functionName = "runRequest"
end sub

sub runRequest()
    req = ParseJson(m.top.requestJson)
    if req = invalid then
        m.top.resultJson = FormatJson({ tag: "error", code: 0, body: "" })
        return
    end if

    transfer = CreateObject("roUrlTransfer")
    transfer.SetUrl(req.url)
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.InitClientCertificates()
    transfer.AddHeader("Accept", "application/json")
    transfer.AddHeader("User-Agent", "Jetsam-Roku/1.0")
    if req.cookie <> invalid and req.cookie <> "" then transfer.AddHeader("Cookie", req.cookie)
    if req.token <> invalid and req.token <> "" then transfer.AddHeader("x-stream-token", req.token)

    method = UCase(req.method)
    body = ""
    if method = "POST" then
        transfer.AddHeader("Content-Type", "application/json")
        body = transfer.PostFromString(req.bodyJson)
    else if method = "DELETE" then
        transfer.SetRequest("DELETE")
        body = transfer.GetToString()
    else
        body = transfer.GetToString()
    end if

    code = transfer.GetResponseCode()
    headers = transfer.GetResponseHeaders()
    setCookie = ""
    if headers <> invalid then
        if headers["Set-Cookie"] <> invalid then setCookie = headers["Set-Cookie"].ToStr()
        if setCookie = "" and headers["set-cookie"] <> invalid then setCookie = headers["set-cookie"].ToStr()
    end if
    m.top.resultJson = FormatJson({
        tag: req.tag,
        code: code,
        body: body,
        setCookie: setCookie
    })
end sub
