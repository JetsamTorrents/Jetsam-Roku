sub init()
    m.poster = m.top.findNode("poster")
    m.title = m.top.findNode("title")
end sub

sub showContent()
    item = m.top.itemContent
    if item = invalid then return
    m.title.text = item.title
    if item.HDPosterUrl <> invalid and item.HDPosterUrl <> "" then
        m.poster.uri = item.HDPosterUrl
    else
        m.poster.uri = ""
    end if
end sub
