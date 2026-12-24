sub Main()
    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.SetMessagePort(port)
    scene = screen.CreateScene("MainScene")
    screen.Show()
    scene.SetFocus(true)
    while true
        msg = Wait(0, port)
        if msg <> invalid and msg.IsScreenClosed() then return
    end while
end sub
