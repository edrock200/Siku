' FarmAvatarPicker: category pills over a strip of farm pictures (see the XML).
' SPDX-License-Identifier: AGPL-3.0-or-later

sub init()
    m.chipsGroup = m.top.findNode("chips")
    m.stripGroup = m.top.findNode("strip")
    m.stripFocus = m.top.findNode("stripFocus")
    m.cats = FarmAv_bundled()
    m.cat = 0            ' the category shown
    m.chipIndex = 0      ' the focused pill
    m.focusIndex = 0     ' the focused picture in the strip
    m.first = 0          ' the strip window's first picture
    m.area = ""          ' "" (not focused) | chips | strip
    m.visibleCells = 12
    m.pitch = 104
    m.size = 88
    m.chips = []
    m.cells = []
    buildChips()
    buildCells()
    m.top.observeField("focusedChild", "onFocusChanged")
    m.top.observeField("catalog", "onCatalog")
    renderStrip()
end sub

' The server's catalog (FarmAv_fromCatalog) replaces the bundled pictures; an empty one keeps them.
' The pills and cells are rebuilt, and the shown category follows the chosen picture.
sub onCatalog()
    cats = Arr_or(m.top.catalog)
    if cats.Count() = 0 then return
    m.cats = cats
    for each b in m.chips
        b.unobserveField("buttonSelected")
        b.unobserveField("width")
        m.chipsGroup.removeChild(b)
    end for
    m.chips = []
    buildChips()
    buildCells()
    m.cat = FarmAv_categoryIndexFor(m.cats, m.top.selected)
    m.chipIndex = m.cat
    m.first = 0
    m.focusIndex = 0
    renderChips()
    renderStrip()
end sub

' What a category or picture is called: the server's label, else the bundled one translated here.
function FarmPick_catText(c as object) as string
    if Str_orEmpty(c.label) <> "" then return c.label
    return FarmPick_categoryLabel(Str_orEmpty(c.id))
end function

function FarmPick_itemText(it as object) as string
    if Str_orEmpty(it.label) <> "" then return it.label
    return FarmPick_label(Mid(Str_orEmpty(it.id), 6))
end function

' ---------- Labels (Silo's catalog: profiles_farm_*) ----------

function FarmPick_categoryLabel(id as string) as string
    if id = "animals" then return Tx("Animals")
    if id = "farmers" then return Tx("Farmers")
    if id = "harvest" then return Tx("Harvest")
    if id = "buildings" then return Tx("Buildings")
    return Tx("Machines")
end function

function FarmPick_label(id as string) as string
    if id = "cow" then return Tx("Cow")
    if id = "hen" then return Tx("Hen")
    if id = "pig" then return Tx("Pig")
    if id = "sheep" then return Tx("Sheep")
    if id = "horse" then return Tx("Horse")
    if id = "sheepdog" then return Tx("Sheepdog")
    if id = "cat" then return Tx("Barn cat")
    if id = "duck" then return Tx("Duck")
    if id = "goat" then return Tx("Goat")
    if id = "donkey" then return Tx("Donkey")
    if id = "rabbit" then return Tx("Rabbit")
    if id = "alpaca" then return Tx("Alpaca")
    if id = "bea" then return Tx("Bea with a red headband")
    if id = "otis" then return Tx("Otis with a white mustache")
    if id = "june" then return Tx("June in a straw hat")
    if id = "kit" then return Tx("Kit in a teal beanie")
    if id = "dev" then return Tx("Dev in a purple turban")
    if id = "rosa" then return Tx("Rosa with red glasses")
    if id = "max" then return Tx("Max with red curls")
    if id = "malik" then return Tx("Malik with locs")
    if id = "hana" then return Tx("Hana in a yellow visor")
    if id = "samir" then return Tx("Samir with a gray beard")
    if id = "lou" then return Tx("Lou with green glasses")
    if id = "amina" then return Tx("Amina in an orange hijab")
    if id = "tala" then return Tx("Tala with a braid")
    if id = "luis" then return Tx("Luis in a cowboy hat")
    if id = "mei" then return Tx("Mei with silver hair")
    if id = "arun" then return Tx("Arun in a blue cap")
    if id = "corn" then return Tx("Corn")
    if id = "pumpkin" then return Tx("Pumpkin")
    if id = "apple" then return Tx("Apple")
    if id = "carrot" then return Tx("Carrot")
    if id = "barn" then return Tx("Barn")
    if id = "silo" then return Tx("Grain silo")
    if id = "windmill" then return Tx("Windmill")
    if id = "farmhouse" then return Tx("Farmhouse")
    if id = "tractor" then return Tx("Tractor")
    if id = "harvester" then return Tx("Combine harvester")
    if id = "pickup" then return Tx("Pickup truck")
    if id = "loader" then return Tx("Skid-steer loader")
    return id
end function

' ---------- Building ----------

sub buildChips()
    for i = 0 to m.cats.Count() - 1
        b = CreateObject("roSGNode", "PillButton")
        b.variant = "glass"
        b.height = 52
        b.fontSize = 21
        b.padX = 26
        b.scaleOnFocus = 1.04
        b.text = FarmPick_catText(m.cats[i])
        b.observeField("buttonSelected", "onChipSelected")
        b.observeField("width", "layoutChips")
        m.chipsGroup.appendChild(b)
        m.chips.Push(b)
    end for
    layoutChips()
    renderChips()
end sub

sub layoutChips()
    gap = 16
    w = 0
    for each b in m.chips
        w = w + b.width
    end for
    w = w + gap * (m.chips.Count() - 1)
    x = (1920 - w) \ 2
    for each b in m.chips
        b.translation = [x, 0]
        x = x + b.width + gap
    end for
end sub

sub renderChips()
    for i = 0 to m.chips.Count() - 1
        m.chips[i].selectedState = (i = m.cat)
    end for
end sub

' One cell per picture slot of the widest category: a tinted disc, the picture in a circle mask,
' the focus ring and the check.
sub buildCells()
    most = 0
    for each c in m.cats
        if c.items.Count() > most then most = c.items.Count()
    end for
    s = m.size
    for i = m.cells.Count() to most - 1
        g = CreateObject("roSGNode", "Group")
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/ui/circle.png"
        bg.width = s
        bg.height = s
        bg.blendColor = "0xFFFFFF14"
        mask = g.createChild("MaskGroup")
        mask.maskUri = "pkg:/images/ui/mask_circle.png"
        mask.maskSize = [s, s]
        img = mask.createChild("Poster")
        img.width = s
        img.height = s
        img.loadWidth = 176
        img.loadHeight = 176
        img.loadDisplayMode = "scaleToZoom"
        ring = g.createChild("Poster")
        ring.uri = "pkg:/images/ui/circle_ring.png"
        ring.width = s + 12
        ring.height = s + 12
        ring.translation = [-6, -6]
        ring.blendColor = "0xEDEDEDFF"
        ring.visible = false
        checkBg = g.createChild("Poster")
        checkBg.uri = "pkg:/images/ui/circle.png"
        checkBg.width = 32
        checkBg.height = 32
        checkBg.translation = [s - 28, s - 28]
        checkBg.blendColor = "0xEDEDEDFF"
        checkBg.visible = false
        check = g.createChild("Poster")
        check.uri = "pkg:/images/icons/check.png"
        check.width = 22
        check.height = 22
        check.translation = [s - 23, s - 23]
        check.blendColor = "0x000000FF"
        check.visible = false
        g.visible = false
        m.stripGroup.appendChild(g)
        m.cells.Push({ group: g, image: img, ring: ring, checkBg: checkBg, check: check, id: "" })
    end for
end sub

' ---------- Rendering ----------

sub renderStrip()
    if m.cells = invalid then return
    items = m.cats[m.cat].items
    count = items.Count()
    if m.focusIndex > count - 1 then m.focusIndex = count - 1
    if m.focusIndex < 0 then m.focusIndex = 0
    m.first = FarmAv_windowStart(m.first, m.focusIndex, count, m.visibleCells)
    shown = count
    if shown > m.visibleCells then shown = m.visibleCells
    x0 = (1920 - (shown * m.pitch - (m.pitch - m.size))) \ 2
    sel = FarmAv_idOf(m.top.selected)
    for i = 0 to m.cells.Count() - 1
        c = m.cells[i]
        slot = i - m.first
        if i < count and slot >= 0 and slot < m.visibleCells then
            id = items[i].id
            ' Keyed by the address, not the id: the server base can arrive after the first draw.
            url = FarmAv_url(m.top.serverUrl, id)
            if c.id <> url then
                c.id = url
                c.image.uri = url
            end if
            c.group.translation = [x0 + slot * m.pitch, 8]
            c.group.visible = true
            c.ring.visible = (m.area = "strip" and i = m.focusIndex)
            c.checkBg.visible = (id = sel)
            c.check.visible = c.checkBg.visible
        else
            c.group.visible = false
            ' A picture far outside the window gives its texture back.
            if i >= count and c.id <> "" then
                c.id = ""
                c.image.uri = ""
            end if
        end if
    end for
end sub

' A choice set from outside (Edit Profile's current picture) opens on its category, as Android TV
' does; a pick made here keeps the category on screen.
sub onSelectedChanged()
    if m.area = "" and FarmAv_idOf(m.top.selected) <> "" then
        i = FarmAv_categoryIndexFor(m.cats, m.top.selected)
        if i <> m.cat then
            m.cat = i
            m.first = 0
            m.focusIndex = 0
            renderChips()
        end if
    end if
    renderStrip()
end sub

' ---------- Focus ----------

sub onFocusChanged()
    if not m.top.isInFocusChain() then
        if m.area <> "" then
            m.area = ""
            renderStrip()
        end if
        return
    end if
    if m.area <> "" then return
    ' Taking focus: the pills from above, the strip from below.
    if m.top.entry = "bottom" then
        focusStrip()
    else
        focusChip(m.cat)
    end if
end sub

sub focusChip(i as integer)
    m.area = "chips"
    m.chipIndex = i
    m.chips[i].setFocus(true)
    renderStrip()
end sub

sub focusStrip()
    m.area = "strip"
    sel = FarmAv_idOf(m.top.selected)
    items = m.cats[m.cat].items
    for i = 0 to items.Count() - 1
        if items[i].id = sel then m.focusIndex = i
    end for
    m.stripFocus.setFocus(true)
    renderStrip()
    announcePicture()
end sub

sub announcePicture()
    items = m.cats[m.cat].items
    if m.focusIndex >= items.Count() then return
    it = items[m.focusIndex]
    id = it.id
    role = Tx("button")
    if FarmAv_ref(id) = m.top.selected then role = Tx("button, selected")
    A11y_say("farm:" + id, FarmPick_itemText(it), role, m.focusIndex, items.Count(), m.stripFocus)
end sub

sub onChipSelected()
    for i = 0 to m.chips.Count() - 1
        if m.chips[i].hasFocus() then showCategory(i)
    end for
end sub

sub showCategory(i as integer)
    if i = m.cat then return
    m.cat = i
    m.first = 0
    m.focusIndex = 0
    renderChips()
    renderStrip()
    Diag_log("[siku-profiles] farm avatars category=" + m.cats[i].id)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if m.area = "chips" then
        if key = "left" and m.chipIndex > 0 then
            focusChip(m.chipIndex - 1)
            return true
        else if key = "right" and m.chipIndex < m.chips.Count() - 1 then
            focusChip(m.chipIndex + 1)
            return true
        else if key = "down" then
            ' The focused pill's pictures, as Android TV's chips select on focus.
            showCategory(m.chipIndex)
            focusStrip()
            return true
        else if key = "up" then
            m.top.exitDir = "up"
            return true
        end if
        return key = "left" or key = "right"
    end if
    if m.area = "strip" then
        count = m.cats[m.cat].items.Count()
        if key = "left" then
            if m.focusIndex > 0 then
                m.focusIndex = m.focusIndex - 1
                renderStrip()
                announcePicture()
            end if
            return true
        else if key = "right" then
            if m.focusIndex < count - 1 then
                m.focusIndex = m.focusIndex + 1
                renderStrip()
                announcePicture()
            end if
            return true
        else if key = "OK" then
            id = m.cats[m.cat].items[m.focusIndex].id
            m.top.selected = FarmAv_toggle(m.top.selected, id)
            Diag_log("[siku-profiles] farm avatar " + id + " picked=" + FarmPick_yesNo(m.top.selected <> ""))
            announcePicture()
            return true
        else if key = "up" then
            focusChip(m.cat)
            return true
        else if key = "down" then
            m.top.exitDir = "down"
            return true
        end if
    end if
    return false
end function

function FarmPick_yesNo(b as boolean) as string
    if b then return "yes"
    return "no"
end function
