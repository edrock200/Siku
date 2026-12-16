' NewProfileScreen: the profile menu's Add Profile (Silo Android #881; see the XML). The form's
' rules and its outcome reading are adapted from Silo-Server/silo-roku, AGPL-3.0
' (source/onboarding/createProfile.bs); the pure parts live in Accounts.brs.
' SPDX-License-Identifier: AGPL-3.0-or-later

sub init()
    m.form = m.top.findNode("form")
    m.spinner = m.top.findNode("spinner")
    m.nameField = m.top.findNode("nameField")
    m.pinField = m.top.findNode("pinField")
    m.childButton = m.top.findNode("childButton")
    m.requestsButton = m.top.findNode("requestsButton")
    m.errorLabel = m.top.findNode("error")
    m.buttonsGroup = m.top.findNode("buttons")
    m.createButton = m.top.findNode("createButton")
    m.cancelButton = m.top.findNode("cancelButton")
    m.title = m.top.findNode("title")
    m.subtitle = m.top.findNode("subtitle")
    m.fields = m.top.findNode("fields")
    m.avatarPicker = m.top.findNode("avatarPicker")
    m.avatarPicker.observeField("exitDir", "onAvatarExit")
    m.farm = false          ' the server hosts the farm pictures (farm_avatars_supported)
    ' AuthTextField's placeholders are not translated with the layout.
    m.nameField.placeholder = Tx("Profile name")
    m.pinField.placeholder = Tx("PIN (optional)")
    m.nameField.a11yLabel = Tx("Name")
    m.createButton.observeField("buttonSelected", "onCreate")
    m.cancelButton.observeField("buttonSelected", "onCancel")
    m.childButton.observeField("buttonSelected", "onChildToggle")
    m.requestsButton.observeField("buttonSelected", "onRequestsToggle")
    m.createButton.observeField("width", "layoutButtons")
    m.cancelButton.observeField("width", "layoutButtons")

    m.child = false
    m.requestsSupported = false   ' the profile list says requests_allowed_supported
    m.requestsAllowed = true
    m.requestsTouched = false
    m.primary = invalid
    m.primaryToken = ""
    ' Opened from the picker's manage mode (Silo Android TV's Add profile tile): the primary profile
    ' is already verified there, so its PIN is not asked again, and the picker (still in manage mode)
    ' reloads its list when this screen closes.
    ' (Read in onProfiles: MainScene sets params after init.)
    m.fromPicker = false
    m.manager = invalid
    m.pinDialog = invalid
    m.state = "loading"     ' loading | form | sending | done
    m.focusKey = "name"     ' avatar | name | pin | child | create | cancel
    m.active = false
    renderChild()
    layoutButtons()
    m.spinner.visible = true
    ' The current list says which profile is the primary one and whether it has a PIN.
    Api_call({ method: "GET", path: "/api/v2/profiles", profile: false, timeout: 15 }, "onProfiles")
end sub

sub onScreenShown()
    m.active = true
    applyFocus()
end sub

sub onScreenHidden()
    m.active = false
end sub

' ---------- The primary profile ----------

sub onProfiles(event as object)
    resp = Api_result(event)
    m.spinner.visible = false
    if not resp.ok or resp.data = invalid or Type(resp.data) <> "roAssociativeArray" then
        Diag_log("[siku-profiles] add profile: the profile list failed status=" + Int(Num_or(resp.status, 0)).ToStr())
        m.global.toast = Api_errorText(resp)
        Nav_close()
        return
    end if
    items = Arr_or(resp.data.items)
    s = m.global.session
    if not Accounts_isTemporary(s) then Accounts_setProfiles(Str_orEmpty(s.accountId), items.Count(), Accounts_maxProfilesOf(resp.data))
    p = Accounts_householdPrimary(items)
    if p = invalid then
        ' No primary known: the picker, where the account's profiles are chosen (Android TV).
        Diag_log("[siku-profiles] add profile: no primary profile; showing the picker")
        openPicker()
        return
    end if
    m.primary = p
    showAvatars(FarmAv_supported(resp.data))
    m.requestsSupported = ProfileManage_requestsSupported(resp.data)
    m.requestsButton.visible = m.requestsSupported
    renderRequests()
    params = m.top.params
    if params <> invalid and Type(params.manager) = "roAssociativeArray" then
        m.fromPicker = true
        m.manager = { id: Str_orEmpty(params.manager.id), token: Str_orEmpty(params.manager.token) }
    end if
    if m.manager <> invalid and m.manager.id = Str_orEmpty(p.id) and (m.manager.token <> "" or not isTrue(p.has_pin)) then
        m.primaryToken = m.manager.token
        Diag_log("[siku-profiles] add profile: form shown (manage mode)")
        showForm()
        return
    end if
    if isTrue(p.has_pin) then
        Diag_log("[siku-profiles] add profile: asking the primary profile's PIN")
        openPin(p)
        return
    end if
    Diag_log("[siku-profiles] add profile: form shown")
    showForm()
end sub

sub openPin(p as object)
    dlg = CreateObject("roSGNode", "AuthPinDialog")
    dlg.profile = p
    dlg.observeField("pinEntered", "onPinEntered")
    dlg.observeField("dismissed", "onPinDismissed")
    m.top.appendChild(dlg)
    m.pinDialog = dlg
    m.form.visible = false
    if m.active then dlg.setFocus(true)
end sub

sub closePin()
    dlg = m.pinDialog
    if dlg = invalid then return
    m.pinDialog = invalid
    dlg.unobserveField("pinEntered")
    dlg.unobserveField("dismissed")
    m.top.removeChild(dlg)
end sub

' Cancel on the primary profile's PIN: back where the menu was.
sub onPinDismissed()
    closePin()
    Diag_log("[siku-profiles] add profile: PIN cancelled")
    Nav_close()
end sub

sub onPinEntered()
    dlg = m.pinDialog
    if dlg = invalid or m.primary = invalid then return
    dlg.error = ""
    dlg.verifying = true
    id = Str_orEmpty(m.primary.id)
    Api_call({ method: "POST", path: "/api/v2/profiles/" + Str_urlEncode(id) + "/verify-pin", body: { pin: dlg.pinEntered }, profile: false, timeout: 15, context: { id: id } }, "onPinVerified")
end sub

sub onPinVerified(event as object)
    resp = Api_result(event)
    dlg = m.pinDialog
    if dlg = invalid or m.primary = invalid or Str_orEmpty(m.primary.id) <> Str_orEmpty(resp.context.id) then return
    dlg.verifying = false
    if resp.ok and resp.data <> invalid and Type(resp.data) = "roAssociativeArray" and not Str_isEmpty(resp.data.profile_token) then
        m.primaryToken = Str_orEmpty(resp.data.profile_token)
        closePin()
        Diag_log("[siku-profiles] add profile: primary PIN accepted; form shown")
        showForm()
        return
    end if
    ' Only a 200 without a token is a wrong PIN; a 404, 422, 403 or 401 shows the server's problem (ProfilePin.brs).
    dlg.error = ProfilePin_errorText(resp)
    Diag_log("[siku-profiles] pin check refused " + ProfilePin_logText(resp))
end sub

' ---------- The form ----------

sub showForm()
    m.state = "form"
    m.form.visible = true
    m.focusKey = "name"
    applyFocus()
end sub

' The farm pictures above the fields (Silo Android #1204): the title moves up and the fields down
' to make room. Without them the form keeps its layout.
sub showAvatars(on as boolean)
    m.farm = on
    m.avatarPicker.visible = on
    if on then
        m.avatarPicker.serverUrl = Str_orEmpty(m.global.session.serverUrl)
        ' The server's pictures and labels in the applied language (Silo Android #1225, silo-roku #170);
        ' the bundled 40 show until it answers, and stay when it fails or lists nothing usable.
        Api_call({ method: "GET", path: FarmAv_catalogPath(I18n_tagOf(I18n_locale())), profile: false, timeout: 10 }, "onAvatarCatalog")
        m.title.translation = [0, 110]
        m.subtitle.translation = [0, 188]
        m.fields.translation = [0, 130]
    else
        m.title.translation = [0, 150]
        m.subtitle.translation = [0, 228]
        m.fields.translation = [0, 0]
    end if
    Diag_log("[siku-profiles] add profile: farm avatars " + Session_boolWord(on))
end sub

sub onAvatarCatalog(event as object)
    resp = Api_result(event)
    cats = []
    if resp.ok then cats = FarmAv_fromCatalog(resp.data)
    pictures = 0
    for each c in cats
        pictures = pictures + c.items.Count()
    end for
    if cats.Count() > 0 then
        m.avatarPicker.catalog = cats
        Diag_log("[siku-profiles] add profile: avatar catalog categories=" + cats.Count().ToStr() + " pictures=" + pictures.ToStr())
    else
        Diag_log("[siku-profiles] add profile: avatar catalog unavailable status=" + Int(Num_or(resp.status, 0)).ToStr() + "; using the bundled pictures")
    end if
end sub

' Down from the picker reaches Name; Up stays on its pills (nothing above them).
sub onAvatarExit()
    if m.state <> "form" then return
    if m.avatarPicker.exitDir = "down" then
        m.focusKey = "name"
        applyFocus()
    end if
end sub

sub renderChild()
    state = Tx("Off")
    if m.child then state = Tx("On")
    m.childButton.text = TxF("Child Profile: {0}", [state])
end sub

sub layoutButtons()
    gap = 24
    w = m.createButton.width + gap + m.cancelButton.width
    x = (1920 - w) \ 2
    m.createButton.translation = [x, 0]
    m.cancelButton.translation = [x + m.createButton.width + gap, 0]
end sub

sub onChildToggle()
    if m.state <> "form" then return
    m.child = not m.child
    m.requestsAllowed = ProfileManage_requestsAfterChild(m.child, m.requestsAllowed, m.requestsTouched)
    if not m.child then m.requestsTouched = false
    renderChild()
    renderRequests()
end sub

sub renderRequests()
    state = Tx("Off")
    if m.requestsAllowed then state = Tx("On")
    m.requestsButton.text = TxF("Allow requests: {0}", [state])
end sub

sub onRequestsToggle()
    if m.state <> "form" then return
    m.requestsAllowed = not m.requestsAllowed
    m.requestsTouched = true
    renderRequests()
end sub

sub showError(msg as string)
    m.errorLabel.text = msg
    m.errorLabel.visible = msg <> ""
end sub

sub onCreate()
    if m.state <> "form" then return
    name = m.nameField.text
    pin = m.pinField.text.Trim()
    problem = Accounts_newProfileProblem(name, pin)
    m.nameField.error = problem = "name"
    m.pinField.error = problem = "pin"
    if problem = "name" then
        showError(Tx("Please enter a name."))
        m.focusKey = "name"
        applyFocus()
        return
    else if problem = "pin" then
        showError(Tx("Enter all 4 digits, or leave the PIN empty for no PIN."))
        m.focusKey = "pin"
        applyFocus()
        return
    end if
    showError("")
    m.state = "sending"
    m.createButton.text = Tx("Creating…")
    headers = { "X-Profile-Id": Str_orEmpty(m.primary.id) }
    if m.primaryToken <> "" then headers["X-Profile-Token"] = m.primaryToken
    ' Never the name or the PIN in the log.
    body = Accounts_newProfileBody(name, pin, m.child)
    ' A farm picture only when one is picked; otherwise the request leaves avatar out (silo-roku #154).
    avatar = ""
    if m.farm then avatar = Str_orEmpty(m.avatarPicker.selected)
    if avatar <> "" then body["avatar"] = avatar
    if m.requestsSupported then body["requests_allowed"] = m.requestsAllowed
    Diag_log("[siku-profiles] add profile: create sent child=" + Session_boolWord(m.child) + " pin=" + Session_boolWord(pin <> "") + " avatar=" + Session_boolWord(avatar <> "") + " requests=" + Session_boolWord(m.requestsSupported and m.requestsAllowed))
    Api_call({ method: "POST", path: "/api/v2/profiles", body: body, profile: false, headers: headers, timeout: 20 }, "onCreated")
end sub

sub onCreated(event as object)
    resp = Api_result(event)
    if m.state <> "sending" then return
    status = Int(Num_or(resp.status, 0))
    code = ""
    if resp.error <> invalid and Type(resp.error) = "roAssociativeArray" then code = Str_orEmpty(resp.error.code)
    outcome = Accounts_createOutcome(status, code)
    Diag_log("[siku-profiles] add profile: create outcome=" + outcome + " status=" + status.ToStr())
    if outcome = "created" then
        openPicker()
    else if outcome = "unconfirmed" then
        ' It may exist: the picker's fresh list says (never sent twice).
        m.global.toastSeconds = 6
        m.global.toast = Tx("No answer came from the server. Check the profile list before trying again.")
        openPicker()
    else if outcome = "verify" then
        m.global.toast = Tx("Enter the primary profile's PIN again, then try again.")
        m.state = "done"
        ' From manage mode: its token went stale; the picker leaves manage mode.
        if m.fromPicker then m.top.result = { changed: true, manageEnded: true }
        Nav_close()
    else
        m.state = "form"
        m.createButton.text = Tx("Create Profile")
        showError(Api_reasonText(resp, Tx("Something went wrong. Try again.")))
        m.focusKey = "create"
        applyFocus()
    end if
end sub

' The account's picker with no profile open, as Switch Profile leads there after a new profile
' (Android TV clears the active profile and opens ProfileSelection).
sub openPicker()
    m.state = "done"
    if m.fromPicker then
        ' Back to the picker that opened this, still in manage mode: it reloads its list.
        Nav_close({ changed: true })
        return
    end if
    s = m.global.session
    if not Accounts_isTemporary(s) then
        c = AA_copy(s)
        c.profileId = ""
        c.profileToken = ""
        c.profileName = ""
        c.profileAvatar = ""
        Session_save(c)
    end if
    m.global.homeDirty = true
    Nav_reset("ProfileScreen", { switching: true })
end sub

sub onCancel()
    if m.state = "sending" then return
    Nav_close()
end sub

' ---------- Focus and keys ----------

function focusOrder() as object
    out = ["name", "pin", "child", "create"]
    if m.requestsSupported then out = ["name", "pin", "child", "requests", "create"]
    if m.farm then out.Unshift("avatar")
    return out
end function

function nodeFor(k as string) as object
    if k = "name" then return m.nameField
    if k = "pin" then return m.pinField
    if k = "child" then return m.childButton
    if k = "requests" then return m.requestsButton
    if k = "cancel" then return m.cancelButton
    if k = "avatar" then return m.avatarPicker
    return m.createButton
end function

sub applyFocus()
    if not m.active then return
    if m.pinDialog <> invalid then
        m.pinDialog.setFocus(true)
        return
    end if
    if m.state = "loading" then
        m.top.setFocus(true)
        return
    end if
    ' Focus inside the picker stays where it is (focusing its parent would take it off the pills).
    if m.focusKey = "avatar" and m.avatarPicker.isInFocusChain() then return
    nodeFor(m.focusKey).setFocus(true)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if m.pinDialog <> invalid then return true ' the dialog handles its own keys
    if key = "back" then
        ' Leaving while a create is on its way would hide its answer: wait for it.
        if m.state = "sending" then return true
        return false
    end if
    if m.state <> "form" then return true
    ' The picker moves within itself and reports leaving through exitDir.
    if m.focusKey = "avatar" then return true
    order = focusOrder()
    k = m.focusKey
    if k = "cancel" then k = "create"
    idx = 0
    for i = 0 to order.Count() - 1
        if order[i] = k then idx = i
    end for
    if key = "up" and idx > 0 then
        m.focusKey = order[idx - 1]
        ' Up into the picker lands on its pictures (the row just above Name).
        if m.focusKey = "avatar" then m.avatarPicker.entry = "bottom"
    else if key = "down" and idx < order.Count() - 1 then
        m.focusKey = order[idx + 1]
    else if key = "right" and m.focusKey = "create" then
        m.focusKey = "cancel"
    else if key = "left" and m.focusKey = "cancel" then
        m.focusKey = "create"
    end if
    applyFocus()
    return true
end function

function isTrue(v as dynamic) as boolean
    t = Type(v)
    if t = "Boolean" or t = "roBoolean" then return v
    return false
end function
