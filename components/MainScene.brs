sub init()
    m.apiBase = "https://jetsam.of.to"
    m.registry = CreateObject("roRegistrySection", "Jetsam")
    m.session = ""
    m.kidsEnabled = m.registry.Read("kids") = "1"
    m.tasks = []
    m.items = []
    m.selectedItem = invalid
    m.detail = invalid
    m.stream = invalid

    m.nav = m.top.findNode("nav")
    m.grid = m.top.findNode("grid")
    m.sources = m.top.findNode("sources")
    m.video = m.top.findNode("video")
    m.status = m.top.findNode("status")
    m.detailTitle = m.top.findNode("detailTitle")
    m.detailOverview = m.top.findNode("detailOverview")
    m.heartbeat = m.top.findNode("heartbeatTimer")

    navContent = CreateObject("roSGNode", "ContentNode")
    labels = ["Home", "Movies", "TV Shows", "Anime", "Search", "Kids Mode", "Sign In / Sign Out"]
    for each label in labels
        child = navContent.CreateChild("ContentNode")
        child.title = label
    end for
    m.nav.content = navContent

    m.nav.ObserveField("itemSelected", "onNavSelected")
    m.grid.ObserveField("itemSelected", "onItemSelected")
    m.sources.ObserveField("itemSelected", "onSourceSelected")
    m.video.ObserveField("state", "onVideoState")
    m.heartbeat.ObserveField("fire", "onHeartbeat")
    m.nav.SetFocus(true)

    request("GET", "/api/kids-mode", invalid, "kids")
end sub

function cookieHeader() as string
    value = ""
    if m.session <> "" then value = "jetsam_session=" + m.session
    if m.kidsEnabled then
        if value <> "" then value = value + "; "
        value = value + "jetsam_kids_mode=1"
    end if
    return value
end function

sub request(method as string, path as string, body as dynamic, tag as string, token as string = "")
    task = CreateObject("roSGNode", "ApiTask")
    bodyJson = ""
    if body <> invalid then bodyJson = FormatJson(body)
    task.requestJson = FormatJson({
        method: method,
        url: m.apiBase + path,
        bodyJson: bodyJson,
        cookie: cookieHeader(),
        token: token,
        tag: tag
    })
    task.ObserveField("resultJson", "onApiResult")
    m.top.AppendChild(task)
    m.tasks.Push(task)
    task.control = "RUN"
end sub

sub onApiResult(event as object)
    raw = event.GetData()
    if raw = invalid then return
    result = ParseJson(raw)
    if result = invalid then return

    if result.setCookie <> invalid then
        parts = result.setCookie.ToStr().Split(";")
        if parts.Count() > 0 then
            pair = parts[0].Trim()
            if pair.Left(15) = "jetsam_session=" then
                m.session = pair.Mid(16)
            end if
        end if
    end if

    payload = ParseJson(result.body)
    tag = result.tag
    if result.code < 200 or result.code >= 300 then
        message = "Request failed (" + result.code.ToStr() + ")"
        if payload <> invalid and payload.error <> invalid then message = payload.error
        m.status.text = message
        return
    end if

    if tag = "home" or tag = "browse" or tag = "search" then
        m.items = []
        if payload <> invalid then
            if payload.movies <> invalid then appendItems(payload.movies)
            if payload.tv <> invalid then appendItems(payload.tv)
            if payload.anime <> invalid then appendItems(payload.anime)
            if payload.items <> invalid then appendItems(payload.items)
            if payload.movie <> invalid then appendItems(payload.movie)
            if payload.genreRows <> invalid then
                for each row in payload.genreRows
                    if row.items <> invalid then appendItems(row.items)
                end for
            end if
        end if
        showItems()
        m.status.text = "Loaded " + m.items.Count().ToStr() + " titles"
    else if tag = "detail" then
        if payload <> invalid and payload.item <> invalid then
            m.detail = payload.item
            m.detailTitle.text = m.detail.title
            m.detailOverview.text = m.detail.overview
            sourceContent = CreateObject("roSGNode", "ContentNode")
            sources = m.detail.sources
            if sources <> invalid then
                for each source in sources
                    child = sourceContent.CreateChild("ContentNode")
                    child.title = source.name
                end for
            end if
            m.sources.content = sourceContent
            m.sources.visible = true
            if sources <> invalid and sources.Count() > 0 then
                m.status.text = "Choose a source and press OK to play"
                m.sources.SetFocus(true)
            else
                m.status.text = "No playable sources are available for this title"
            end if
        end if
    else if tag = "stream" then
        if payload <> invalid then
            m.stream = payload
            playStream()
        end if
    else if tag = "kids" or tag = "kids-toggle" then
        if payload <> invalid then
            m.kidsEnabled = payload.enabled = true
            if m.kidsEnabled then
                m.registry.Write("kids", "1")
            else
                m.registry.Write("kids", "0")
            end if
            m.registry.Flush()
            loadHome()
            if m.kidsEnabled then
                m.status.text = "Kids Mode enabled"
            else
                m.status.text = "Kids Mode disabled"
            end if
        end if
    else if tag = "login" then
        if payload <> invalid and payload.requires2fa = true then
            m.challenge = payload.challenge
            showKeyboard("Two-factor code", "Enter your authenticator or recovery code", "2fa")
        else if payload <> invalid and payload.user <> invalid then
            m.status.text = "Signed in as " + payload.user.username
            loadHome()
        end if
    else if tag = "2fa" then
        if payload <> invalid and payload.user <> invalid then
            m.status.text = "Signed in as " + payload.user.username
            loadHome()
        end if
    else if tag = "heartbeat" then
        if result.code < 200 or result.code >= 300 then m.status.text = "Playback connection lost"
    else if tag = "stop" then
        m.stream = invalid
    else if tag = "logout" then
        m.status.text = "Signed out"
    end if
end sub

sub appendItems(list as object)
    for each item in list
        if item <> invalid and item.publicId <> invalid then m.items.Push(item)
    end for
end sub

sub showItems()
    content = CreateObject("roSGNode", "ContentNode")
    for each item in m.items
        child = content.CreateChild("ContentNode")
        child.title = item.title
        if item.poster <> invalid and item.poster <> "" then child.HDPosterUrl = absoluteUrl(item.poster)
    end for
    m.grid.content = content
    m.grid.visible = true
    m.sources.visible = false
    m.detailTitle.text = ""
    m.detailOverview.text = ""
    m.grid.SetFocus(true)
end sub

function absoluteUrl(path as string) as string
    if Left(path, 4) = "http" then return path
    if Left(path, 1) <> "/" then path = "/" + path
    return m.apiBase + path
end function

sub loadHome()
    m.status.text = "Loading Jetsam..."
    request("GET", "/api/catalog/home", invalid, "home")
end sub

sub onNavSelected(event as object)
    index = event.GetData()
    if index = 0 then
        loadHome()
    else if index = 1 then
        request("GET", "/api/catalog/browse?kind=movie&page=1&limit=40", invalid, "browse")
    else if index = 2 then
        request("GET", "/api/catalog/browse?kind=tv&page=1&limit=40", invalid, "browse")
    else if index = 3 then
        request("GET", "/api/catalog/browse?kind=anime&page=1&limit=40", invalid, "browse")
    else if index = 4 then
        showKeyboard("Search Jetsam", "Enter a title", "search")
    else if index = 5 then
        request("POST", "/api/kids-mode", { enabled: not m.kidsEnabled }, "kids-toggle")
    else if index = 6 then
        if m.session <> "" then
            request("POST", "/api/auth/logout", {}, "logout")
            m.session = ""
            m.status.text = "Signed out"
        else
            showKeyboard("Sign in", "Enter your username or email", "login-user")
        end if
    end if
end sub

sub showKeyboard(title as string, prompt as string, tag as string)
    dialog = CreateObject("roSGNode", "StandardKeyboardDialog")
    dialog.title = title
    dialog.message = [prompt]
    dialog.text = ""
    dialog.buttons = ["Continue", "Cancel"]
    if tag = "login-password" then
        dialog.keyboardDomain = "password"
        dialog.textEditBox.secureMode = true
        dialog.textEditBox.secureLastCharacter = true
    end if
    if tag = "2fa" then dialog.keyboardDomain = "generic"
    dialog.ObserveField("buttonSelected", "onKeyboardSelected")
    m.keyboard = dialog
    m.keyboardTag = tag
    m.top.dialog = dialog
    dialog.Show()
end sub

sub onKeyboardSelected(event as object)
    if m.keyboard = invalid then return
    selected = event.GetData()
    value = m.keyboard.text
    tag = m.keyboardTag
    m.top.dialog = invalid
    m.keyboard = invalid
    if selected <> 0 then return

    if tag = "search" then
        if value.Trim() <> "" then request("GET", "/api/search?q=" + UrlEncode(value.Trim()) + "&kind=all", invalid, "search")
    else if tag = "login-user" then
        m.loginIdentifier = value.Trim()
        showKeyboard("Sign in", "Enter your password", "login-password")
    else if tag = "login-password" then
        request("POST", "/api/auth/login", { identifier: m.loginIdentifier, password: value }, "login")
    else if tag = "2fa" then
        request("POST", "/api/auth/2fa/verify", { challenge: m.challenge, code: value.Trim() }, "2fa")
    end if
end sub

function UrlEncode(value as string) as string
    return value.Replace(" ", "%20").Replace("&", "%26").Replace("?", "%3F").Replace("#", "%23")
end function

sub onItemSelected(event as object)
    index = event.GetData()
    if index < 0 or index >= m.items.Count() then return
    m.selectedItem = m.items[index]
    m.status.text = "Loading " + m.selectedItem.title + "..."
    request("GET", "/api/item/" + m.selectedItem.publicId, invalid, "detail")
end sub

sub onSourceSelected(event as object)
    if m.detail = invalid or m.detail.sources = invalid then return
    index = event.GetData()
    if index < 0 or index >= m.detail.sources.Count() then return
    source = m.detail.sources[index]
    request("POST", "/api/stream", {
        itemKey: m.detail.publicId,
        sourceId: source.id,
        title: m.detail.title
    }, "stream")
end sub

sub playStream()
    if m.stream = invalid then return
    content = CreateObject("roSGNode", "ContentNode")
    content.url = absoluteUrl(m.stream.playlistUrl)
    content.title = m.detail.title
    content.streamformat = "hls"
    content.httpCertificatesFile = "common:/certs/ca-bundle.crt"
    cookies = []
    if m.session <> "" then cookies.Push("dom=jetsam.of.to;path=/;name=jetsam_session;val=" + m.session + ";")
    if m.kidsEnabled then cookies.Push("dom=jetsam.of.to;path=/;name=jetsam_kids_mode;val=1;")
    content.httpCookies = cookies
    m.video.content = content
    m.video.visible = true
    m.grid.visible = false
    m.nav.visible = false
    m.sources.visible = false
    m.video.SetFocus(true)
    m.video.control = "play"
    m.heartbeat.control = "start"
    m.status.text = "Playing " + m.detail.title
end sub

sub onHeartbeat()
    if m.stream = invalid then return
    request("POST", "/api/stream/" + m.stream.sessionId + "/heartbeat", { type: "alive" }, "heartbeat", m.stream.token)
end sub

sub onVideoState(event as object)
    state = event.GetData()
    if state = "finished" or state = "error" then stopPlayback()
end sub

sub stopPlayback()
    if m.stream <> invalid then
        request("DELETE", "/api/stream/" + m.stream.sessionId, {}, "stop", m.stream.token)
    end if
    m.heartbeat.control = "stop"
    m.video.control = "stop"
    m.video.visible = false
    m.nav.visible = true
    m.grid.visible = true
    m.nav.SetFocus(true)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "back" and m.video.visible then
        stopPlayback()
        return true
    end if
    if key = "back" and m.sources.visible then
        m.sources.visible = false
        m.grid.SetFocus(true)
        return true
    end if
    if key = "back" and m.grid.visible then
        m.nav.SetFocus(true)
        return true
    end if
    return false
end function
