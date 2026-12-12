-- DisenchantHelper / UI.lua
-- [일괄 추출] 버튼, 선택 목록 창, [선택 아이템 추출] 보안 버튼, 상태 표시, 복사 창

local _, DH = ...
local API = DH.API

local UI = {}
DH.UI = UI

local ROWS = 8
local ROW_H = 26
local WIN_W, WIN_H = 300, 442

-- 가방 프레임이 하나라도 열려 있는지
local function AnyBagShown()
    for _, f in ipairs(DH.Bags.GetContainerFrames()) do
        if f:IsShown() then return true end
    end
    return false
end


---------------------------------------------------------------------------
-- 보안 추출 버튼 (선택 목록의 다음 아이템 1개를 추출)
-- 이름이 Bindings.xml 의 CLICK 바인딩과 같아야 함
---------------------------------------------------------------------------
local function CreateCastButton(parent)
    local b = CreateFrame("Button", "DisenchantHelperBatchCastButton", parent,
        "SecureActionButtonTemplate")
    b:SetSize(WIN_W - 28, 32)
    -- (1.7.0) 공통 주 단추(청록) 모양. 보안 단추라 S.NewButton을 쓰지 않고 같은 색만 입힘
    local S = DH.Skin
    local T = S.T
    b.cBg = b:CreateTexture(nil, "BACKGROUND")
    b.cBg:SetAllPoints(b)
    b.cText = S.Text(b, true, S.TYPE.body, T.accentInk)
    b.cText:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.cText:SetText("선택 아이템 추출")
    b.cEdge = S.Edge(b, T.accent, 1)
    function b.Paint(self, on, hover)
        S.Solid(self.cBg, on and T.accentDeep or T.bg3, (on and hover) and 0.85 or 1)
        S.Ink(self.cText, on and T.accentInk or T.muted)
        self.cEdge:Color(on and T.accent or T.lineStrong, 1)
    end
    b:Paint(false)
    b:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
    b:SetScript("PreClick", function(self) DH.Batch:PrepareSecureButton(self) end)
    b:SetScript("PostClick", function(self) DH.Batch:OnSecureButtonPostClick(self) end)
    b:SetScript("OnEnter", function(self)
        self:Paint(self:IsEnabled(), true)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("선택 아이템 추출", 1, 0.82, 0)
        GameTooltip:AddLine("누를 때마다 선택된 아이템을 1개씩 순서대로 마력 추출합니다.", 1, 1, 1, true)
        GameTooltip:AddLine("게임 보안 정책상 클릭(또는 키 입력) 1번에 1개만 추출할 수 있습니다.", 0.7, 0.7, 0.7, true)
        GameTooltip:AddLine("단축키 지정: 게임 메뉴 > 설정 > 단축키 > 애드온 > 마력 추출 도우미", 0.4, 0.8, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) self:Paint(self:IsEnabled()); GameTooltip:Hide() end)
    return b
end

---------------------------------------------------------------------------
-- 선택 목록 창
---------------------------------------------------------------------------
local function SetItemTooltip(owner, e)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if e.bag and e.slot then
        pcall(GameTooltip.SetBagItem, GameTooltip, e.bag, e.slot)
    elseif e.link then
        pcall(GameTooltip.SetHyperlink, GameTooltip, e.link)
    end
    GameTooltip:Show()
end

local function CreateRow(parent, i)
    local S = DH.Skin
    local T = S.T
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(WIN_W - 36, ROW_H - 2)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(i - 1) * ROW_H)

    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    S.Solid(hl, T.bg4, 1)
    row.bar = row:CreateTexture(nil, "ARTWORK")   -- 다음 추출 대상 표시(왼쪽 청록 막대)
    row.bar:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    row.bar:SetWidth(2)
    S.Solid(row.bar, T.accent, 1)

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW_H - 6, ROW_H - 6)
    row.icon:SetPoint("LEFT", 6, 0)

    row.remove = S.IconButton(row, "×", function() if row.entry then DH.Batch:RemoveEntry(row.entry) end end, 20)
    row.remove:SetPoint("RIGHT", -2, 0)
    row.remove:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("선택 해제")
        GameTooltip:Show()
    end)
    row.remove:HookScript("OnLeave", function() GameTooltip:Hide() end)

    row.count = S.Text(row, false, S.TYPE.caption, T.text2)
    row.count:SetPoint("RIGHT", row.remove, "LEFT", -6, 0)
    row.mark = S.Text(row, false, S.TYPE.caption, T.accentText)
    row.mark:SetPoint("RIGHT", row.count, "LEFT", -6, 0)

    row.name = S.Text(row, false, S.TYPE.bodyS, T.text)
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.name:SetPoint("RIGHT", row.mark, "LEFT", -4, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row:SetScript("OnEnter", function(self) if self.entry then SetItemTooltip(self, self.entry) end end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

function UI:CreateBatchWindow()
    if self.window then return end
    local S = DH.Skin
    local T = S.T
    local f = CreateFrame("Frame", "DisenchantHelperBatchFrame", UIParent)
    f:SetSize(WIN_W, WIN_H)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        DH.db.batchPos = { point, relPoint, x, y }
    end)
    f:Hide()

    -- (1.7.0) 공통 작은 창 모양: 머리 띠 + 목록 카드 + 진행 카드 + 단추
    f.head = S.MiniHead(f, "일괄 추출", 15)
    local close = S.IconButton(f, "×", function() if not InCombatLockdown() then f:Hide() end end)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -8)

    -- 목록 카드
    local listBg = S.Card(f, WIN_W - 28, ROWS * ROW_H + 28)
    listBg:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -48)
    local content = CreateFrame("Frame", nil, listBg)
    content:SetPoint("TOPLEFT", 4, -4)
    content:SetSize(WIN_W - 36, ROWS * ROW_H)
    f.rows = {}
    for i = 1, ROWS do f.rows[i] = CreateRow(content, i) end
    f.offset = 0

    local empty = S.Text(listBg, false, S.TYPE.bodyS, T.text2)
    empty:SetPoint("CENTER")
    empty:SetWidth(WIN_W - 60)
    empty:SetJustifyH("CENTER")
    pcall(empty.SetSpacing, empty, 4)
    empty:SetText("선택된 아이템이 없습니다.\n가방의 보라 테두리 아이템을 클릭하면\n선택되고 파란 테두리로 바뀝니다.")
    f.empty = empty

    listBg:EnableMouseWheel(true)
    listBg:SetScript("OnMouseWheel", function(_, delta)
        local maxOff = math.max(0, DH.Batch:Count() - ROWS)
        f.offset = math.min(maxOff, math.max(0, f.offset - delta))
        UI:RefreshBatchWindow()
    end)

    f.countText = S.Text(listBg, false, S.TYPE.caption, T.text2)
    f.countText:SetPoint("BOTTOMLEFT", listBg, "BOTTOMLEFT", 10, 7)
    f.pageText = S.Text(listBg, false, S.TYPE.caption, T.text2)
    f.pageText:SetPoint("BOTTOMRIGHT", listBg, "BOTTOMRIGHT", -10, 7)

    -- 진행 카드
    f.panel = S.Panel(f, true)
    f.panel:Place(14, -292, WIN_W - 28, 62)
    f.statusText = S.Text(f, false, S.TYPE.bodyS, T.text)
    f.statusText:SetPoint("TOPLEFT", f, "TOPLEFT", 26, -299)
    f.statusText:SetWidth(WIN_W - 50)
    f.statusText:SetJustifyH("LEFT")
    f.statusText:SetWordWrap(true)
    pcall(f.statusText.SetMaxLines, f.statusText, 2)
    f.remainText = S.Text(f, false, S.TYPE.caption, T.text2)
    f.remainText:SetPoint("TOPLEFT", f, "TOPLEFT", 26, -335)

    -- 버튼
    local bw = math.floor((WIN_W - 28 - 6) / 2)
    local selAll = S.NewButton(f, "추출 가능 전체 선택", "secondary", bw, 28)
    selAll:SetPoint("BOTTOMLEFT", 14, 50)
    selAll:SetScript("OnClick", function() DH.Batch:SelectAll() end)

    local clear = S.NewButton(f, "전체 선택 해제", "secondary", bw, 28)
    clear:SetPoint("LEFT", selAll, "RIGHT", 6, 0)
    clear:SetScript("OnClick", function() DH.Batch:ClearAll() end)

    local cast = CreateCastButton(f)
    cast:SetPoint("BOTTOM", 0, 12)
    f.cast = cast

    f:SetScript("OnShow", function()
        DH.Bags:SetBatchMode(true)
        UI:RefreshBatchWindow()
        PlaySound(SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_OPEN or 839)
    end)
    f:SetScript("OnHide", function()
        DH.Bags:SetBatchMode(false)
        PlaySound(SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_CLOSE or 840)
    end)

    self.window = f
    self:PositionBatchWindow()
end

function UI:PositionBatchWindow()
    local f = self.window
    if not f or InCombatLockdown() then return end
    f:ClearAllPoints()
    local pos = DH.db and DH.db.batchPos
    if pos then
        f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
        return
    end
    local bagFrame = UI:GetMainBagFrame()
    if bagFrame and bagFrame:IsShown() then
        f:SetPoint("BOTTOMRIGHT", bagFrame, "BOTTOMLEFT", -90, 0)
    else
        f:SetPoint("RIGHT", UIParent, "RIGHT", -260, 0)
    end
end

function UI:RefreshBatchWindow()
    local f = self.window
    if not f or not f:IsShown() then return end
    local list = DH.Batch.list
    local n = #list
    f.offset = math.min(f.offset, math.max(0, n - ROWS))
    local nextE = DH.Batch:GetNext()
    for i = 1, ROWS do
        local row = f.rows[i]
        local e = list[f.offset + i]
        if e then
            row.entry = e
            row.icon:SetTexture(e.icon)
            local r, g, b = 1, 1, 1
            if e.quality and C_Item and C_Item.GetItemQualityColor then
                local ok, cr, cg, cb = pcall(C_Item.GetItemQualityColor, e.quality)
                if ok and cr then r, g, b = cr, cg, cb end
            elseif e.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[e.quality] then
                local c = ITEM_QUALITY_COLORS[e.quality]
                r, g, b = c.r, c.g, c.b
            end
            row.name:SetText(e.name)
            row.name:SetTextColor(r, g, b)
            row.count:SetText((e.count or 1) .. "개")
            row.mark:SetText(e == nextE and "다음" or "")
            row.bar:SetShown(e == nextE)
            row:Show()
        else
            row.entry = nil
            row:Hide()
        end
    end
    f.empty:SetShown(n == 0)
    if n > ROWS then
        f.pageText:SetText(string.format("%d-%d / %d (휠로 이동)", f.offset + 1, math.min(n, f.offset + ROWS), n))
    else
        f.pageText:SetText("")
    end
    f.countText:SetText(n > 0 and ("선택 " .. n .. "개") or "")
    f.remainText:SetText(string.format("남은 아이템 %d개 · 추출 완료 |cff8fd3c1%d개|r", n, DH.Batch.completed))
    f.statusText:SetText(DH.Batch:GetStatusText())
    f.cast:SetEnabled(n > 0)
    f.cast:Paint(n > 0)
end

function UI:ToggleBatchWindow()
    self:CreateBatchWindow()
    if InCombatLockdown() then
        DH:Print("전투 중에는 일괄 추출 창을 열거나 닫을 수 없습니다.")
        return
    end
    if self.window:IsShown() then
        self.window:Hide()
    else
        -- 일괄 추출 창은 가방과 함께 쓰는 창: 가방이 닫혀 있으면 가방도 함께 엶
        if not AnyBagShown() and OpenAllBags then pcall(OpenAllBags) end
        self.window:Show()
    end
end

---------------------------------------------------------------------------
-- 가방에 [일괄 추출] 버튼 (표시 ON/OFF 버튼이 아니라 선택 목록 창을 여는 기능 버튼)
---------------------------------------------------------------------------
function UI:GetMainBagFrame()
    local combined = _G.ContainerFrameCombinedBags
    if combined and combined:IsShown() then return combined end
    -- 기본 가방(가방 ID 0)을 보여 주는 프레임
    for _, f in ipairs(DH.Bags.GetContainerFrames()) do
        if f:IsShown() and f ~= combined then
            local id = f.GetBagID and select(2, pcall(f.GetBagID, f))
            if id == nil and f.GetID then id = f:GetID() end
            if id == 0 then return f end
        end
    end
end

-- 가방이 모두 닫히면 일괄 추출 창도 함께 닫음 (가방을 다시 열어도 자동으로 열리지 않음)
function UI:CloseWithBags()
    local f = self.window
    if not f or not f:IsShown() or AnyBagShown() then return end
    if InCombatLockdown() then return end   -- 전투 중에는 전투 시작 시 이미 닫혀 있음
    f:Hide()
end

function UI:UpdateBagButton()
    local b = self.bagButton
    if not b then return end
    local frame = DH:IsActive() and self:GetMainBagFrame() or nil
    if frame then
        b:SetParent(frame)
        b:SetFrameLevel(frame:GetFrameLevel() + 10)
        b:ClearAllPoints()
        b:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", -2, 6)
        b:Show()
    else
        b:Hide()
    end
end

function UI:CreateBagButton()
    if self.bagButton then return end
    local b = CreateFrame("Button", "DisenchantHelperBagButton", UIParent, "UIPanelButtonTemplate")
    b:SetSize(84, 22)
    b:SetText("일괄 추출")
    b:Hide()
    b:SetScript("OnClick", function() UI:ToggleBatchWindow() end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("일괄 추출", 1, 0.82, 0)
        GameTooltip:AddLine("여러 아이템을 선택해 순서대로 마력 추출합니다.", 1, 1, 1, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cffb84dff보라 테두리|r 추출 가능   |cff3388ff파란 테두리|r 선택된 아이템", 1, 1, 1)
        GameTooltip:AddLine((DH.MODIFIER_LABEL[DH.db.modifier] or "Alt") ..
            " + 좌클릭: 창을 열지 않고 바로 마력 추출", 0.8, 0.5, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.bagButton = b

    for _, f in ipairs(DH.Bags.GetContainerFrames()) do
        f:HookScript("OnShow", function() UI:UpdateBagButton() end)
        f:HookScript("OnHide", function()
            -- B 키 등으로 여러 가방이 차례로 닫히므로 한 프레임 뒤에 확인
            C_Timer.After(0, function()
                UI:UpdateBagButton()
                UI:CloseWithBags()
            end)
        end)
    end
end

---------------------------------------------------------------------------
-- 복사 창 (진단 / 오류 내용을 Ctrl+C 로 복사해 제보)
---------------------------------------------------------------------------
function UI:ShowCopyBox(titleText, text)
    if not self.copy then
        local S = DH.Skin
        local f = CreateFrame("Frame", "DisenchantHelperCopyFrame", UIParent)
        f:SetSize(460, 320)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        -- (1.7.1) 공통 머리 띠 + 글 카드 하나
        f.head = S.MiniHead(f, "", 15)
        f.panel = S.Panel(f)
        f.panel:Place(14, -48, 432, 258)
        local x = S.IconButton(f, "×", function() f:Hide() end)
        x:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -8)
        local hint = S.Text(f, false, S.TYPE.caption, S.T.text2)
        hint:SetPoint("TOPLEFT", f, "TOPLEFT", 26, -58)
        hint:SetText("Ctrl+A 로 전체 선택, Ctrl+C 로 복사해서 전달해 주세요.")
        local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 26, -80)
        sf:SetPoint("BOTTOMRIGHT", -44, 22)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetFontObject("ChatFontNormal")
        eb:SetWidth(384)
        eb:SetTextColor(S.T.text[1], S.T.text[2], S.T.text[3])
        eb:SetAutoFocus(false)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)
        sf:SetScrollChild(eb)
        f.eb = eb
        self.copy = f
        tinsert(UISpecialFrames, "DisenchantHelperCopyFrame")
    end
    local f = self.copy
    f.head.title:SetText(titleText or "")
    f.eb:SetText(text or "")
    f:Show()
    f.eb:SetFocus()
    f.eb:HighlightText()
end

---------------------------------------------------------------------------
-- 이벤트
---------------------------------------------------------------------------
DH:On("INIT", function()
    UI:CreateBagButton()
    UI:CreateBatchWindow()
    UI:UpdateBagButton()
end)

DH:On("SELECTION_CHANGED", function() UI:RefreshBatchWindow() end)
DH:On("ACTIVE_CHANGED", function()
    UI:UpdateBagButton()
    if not DH:IsActive() and UI.window and UI.window:IsShown() and not InCombatLockdown() then UI.window:Hide() end
end)
DH:On("BATCH_STATUS", function() UI:RefreshBatchWindow() end)
DH:On("ITEM_DATA_READY", function() UI:RefreshBatchWindow() end)

DH:RegisterEvent("BAG_OPEN", function() C_Timer.After(0, function() UI:UpdateBagButton() end) end)

-- 전투 시작 직전(잠금 전)에 창을 닫음: 보안 버튼이 포함된 창은 전투 중 숨길 수 없기 때문
-- 선택 목록은 유지되므로 전투 후 다시 열면 이어서 진행할 수 있음
DH:RegisterEvent("PLAYER_REGEN_DISABLED", function()
    if UI.window and UI.window:IsShown() then
        UI.window:Hide()
        UI.closedByCombat = true
    end
end)
DH:RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if UI.closedByCombat then
        UI.closedByCombat = nil
        if DH.Batch:Count() > 0 then
            DH:Print("전투가 끝났습니다. 가방의 [일괄 추출] 버튼으로 이어서 진행할 수 있습니다.")
        end
    end
end)
