' SPDX-License-Identifier: AGPL-3.0-or-later

sub init()
    m.body = m.top.findNode("body")
    m.bg = m.top.findNode("bg")
    m.ring = m.top.findNode("ring")
    m.icon = m.top.findNode("icon")
    m.label = m.top.findNode("label")
    m.fillClip = m.top.findNode("fillClip")
    m.fillBar = m.top.findNode("fillBar")
    m.timed = false
    m.font = CreateObject("roSGNode", "Font")
    m.font.uri = "pkg:/fonts/Inter-semibold.otf"
    m.label.font = m.font
    m.labelRest = invalid
    m.fonts = {}
    m.top.focusable = true
    m.top.observeField("focusedChild", "applyState")
    layout()
end sub

function capsuleUri(h as integer, ring as boolean) as string
    ' 9-patch radii available: 6..42 (images/ui). Pick the largest that fits a capsule.
    radii = [42, 40, 38, 32, 30, 28, 26, 22, 20, 16, 14, 12, 8, 6]
    r = 6
    for each candidate in radii
        if candidate * 2 <= h then
            r = candidate
            exit for
        end if
    end for
    if ring then return "pkg:/images/ui/r" + r.ToStr() + "_ring2.9.png"
    return "pkg:/images/ui/r" + r.ToStr() + ".9.png"
end function

sub layout()
    h = m.top.height
    ' Measure and place the label at rest (a focused one is drawn unscaled in a larger font).
    m.label.setFields({ scale: [1.0, 1.0], scaleRotateCenter: [0.0, 0.0] })
    m.label.font = m.font
    m.font.size = m.top.fontSize
    m.label.text = m.top.text
    m.label.width = 0
    textW = Label_width(m.label)
    iconSize = Int(h * 0.42)
    hasIcon = not Str_isEmpty(m.top.iconUri)
    contentW = textW
    if hasIcon then
        if textW > 0 then contentW = textW + iconSize + 14 else contentW = iconSize
    end if
    w = contentW + m.top.padX * 2
    if w < m.top.minWidth then w = m.top.minWidth
    if m.top.fixedWidth > 0 then w = m.top.fixedWidth
    if not hasIcon and m.top.text = "" then w = h

    m.bg.uri = capsuleUri(h, false)
    m.ring.uri = capsuleUri(h, true)
    m.bg.width = w
    m.bg.height = h
    m.ring.width = w
    m.ring.height = h
    m.fillBar.uri = m.bg.uri
    m.fillBar.width = w
    m.fillBar.height = h
    m.fillW = w

    startX = (w - contentW) / 2
    if hasIcon then
        m.icon.visible = true
        m.icon.uri = m.top.iconUri
        m.icon.width = iconSize
        m.icon.height = iconSize
        m.icon.translation = [startX, (h - iconSize) / 2]
        m.label.translation = [startX + iconSize + 14, 0]
        m.label.width = textW + 2
    else
        m.icon.visible = false
        m.label.translation = [startX, 0]
        m.label.width = textW + 2
    end if
    m.label.height = h
    m.body.scaleRotateCenter = [w / 2, h / 2]
    m.labelRest = FocusText_rest(m.label)
    m.top.width = Int(w + 0.5) ' `width` is an integer field; a float would be dropped on device (pitfall 5)
    applyState()
    applyFill()
end sub

sub applyState()
    focused = m.top.hasFocus()
    v = m.top.variant
    if focused then
        m.bg.visible = true
        m.bg.blendColor = "0xEDEDEDFF"
        m.ring.visible = false
        m.label.color = "0x000000FF"
        m.icon.blendColor = "0x000000FF"
        if m.timed then
            ' The timer runs solid over the capsule at 70%.
            m.bg.blendColor = "0xEDEDEDB3"
            m.fillBar.blendColor = "0xEDEDEDFF"
        end if
        s = m.top.scaleOnFocus
        m.body.scale = [s, s]
        placeLabel(s)
    else
        m.body.scale = [1, 1]
        placeLabel(1.0)
        m.label.color = "0xEDEDEDFF"
        m.icon.blendColor = "0xEDEDEDFF"
        if v = "plain" then
            m.bg.visible = false
            m.ring.visible = false
            m.label.color = "0xEDEDED9E"
            m.icon.blendColor = "0xEDEDED9E"
        else if v = "solid" then
            m.bg.visible = true
            m.bg.blendColor = "0xFFFFFFC2"
            m.ring.visible = false
            m.label.color = "0x000000FF"
            m.icon.blendColor = "0x000000FF"
        else
            m.bg.visible = true
            if m.top.selectedState then
                m.bg.blendColor = "0xFFFFFF38"
            else
                m.bg.blendColor = "0xFFFFFF14"
            end if
            m.ring.visible = true
            m.ring.blendColor = "0xFFFFFF24"
        end if
        m.fillBar.blendColor = "0xFFFFFF29"
        if v = "solid" and m.timed then
            ' A resume shade on the solid Play button (Silo Android #1263): the watched share solid,
            ' the rest of the capsule dimmer.
            m.bg.blendColor = "0xFFFFFF8C"
            m.fillBar.blendColor = "0xFFFFFFFF"
        end if
    end if
    if m.top.disabled then m.body.opacity = 0.4 else m.body.opacity = 1.0
    announce(focused)
end sub

' The timer fill (timerFill): the full capsule, clipped from the right, so its left end stays round.
sub applyFill()
    if m.fillClip = invalid then return
    f = m.top.timerFill
    timed = f >= 0
    if timed <> m.timed then
        m.timed = timed
        applyState()
    end if
    if f > 1 then f = 1
    w = 0
    if m.fillW <> invalid then w = Int(m.fillW * f + 0.5)
    if not timed or w <= 0 then
        m.fillClip.visible = false
        return
    end if
    m.fillClip.clippingRect = [0, 0, w, m.top.height]
    m.fillClip.visible = true
end sub

' Screen reader: "Play, button, 1 of 4" among the buttons next to it.
sub announce(focused as boolean)
    if not focused then
        A11y_blur(A11y_id())
        return
    end if
    label = m.top.a11yLabel
    if label = "" then label = m.top.text
    role = Tx("button")
    if m.top.disabled then role = Tx("button, unavailable")
    if m.top.selectedState then role = Tx("button, selected")
    p = A11y_position(m.top, ["PillButton", "DetailCircleButton"])
    A11y_say(A11y_id(), label, role, p.idx, p.count)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if key = "OK" and press then
        if not m.top.disabled then m.top.buttonSelected = true
        return true
    end if
    return false
end function

' Roku resamples a scaled Label's glyphs (blurred text): the label keeps scale 1 inside the scaled
' capsule and is set at the scaled size, rounded down so it never outgrows its box (FocusText.brs).
sub placeLabel(s as float)
    if m.labelRest = invalid then return
    FocusText_place(m.label, m.labelRest, m.body.scaleRotateCenter, s, s, m.fonts)
end sub
