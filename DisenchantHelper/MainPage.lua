-- (1.5.0) 아제로스 비서 통합 메인 창(코어 0.4.1+) 아이템 › 마력 추출 페이지 (메인 창 2단계, 승인 A5 ③ "목록만 통합, 단추 창 유지")
--   · 이 페이지는 일괄 추출 "선택 목록"을 B안 모양으로 보여 줍니다: 고른 아이템·다음 대상·남은 수·추출 완료·진행 상태.
--     [추출 가능 전체 선택] [전체 선택 해제] [해제](줄마다)는 일괄 추출 창의 단추와 같은 함수(DH.Batch)를 부릅니다.
--   · 실제 추출 단추(보안 단추 DisenchantHelperBatchCastButton)와 단축키는 지금처럼 가방 옆 작은 일괄 추출 창에만 있습니다.
--     보안 단추를 메인 창에 넣으면 전투 중에 메인 창을 닫을 수 없게 되기 때문입니다. [일괄 추출 창 열기]가 그 창(과 가방)을 엽니다.
--   · 고르기(가방의 보라 테두리 아이템 클릭)는 일괄 추출 창이 열려 있을 때만 됩니다(지금과 같음).
--   · 마법부여가 없거나 비서에서 꺼 두었으면 꺼진 이유만 보입니다.
--   · 새 전역·새 저장 칸 없음. 코어가 없거나 0.4.1보다 오래되었으면 아무것도 하지 않습니다.
local _, DH = ...

local PAGE_CAT, PAGE_ID = "item", "disenchant"
local ROWS, ROW_H = 10, 32
local RIGHT_W = 220

local P = {}
DH.MainPage = P

local function Core()
    local ac = rawget(_G, "AzerothCompanion")
    if type(ac) ~= "table" or type(ac.RegisterPage) ~= "function" or type(ac.UsesMainWindow) ~= "function" then return nil end
    return ac
end

local function Skin()
    local ac = Core()
    local s = ac and type(ac.Get) == "function" and ac.Get("Skin") or nil
    if type(s) ~= "table" or type(s.T) ~= "table" or type(s.NewButton) ~= "function" then return nil end
    return s
end

local function QualityColor(q)
    if q and C_Item and C_Item.GetItemQualityColor then
        local ok, r, g, b = pcall(C_Item.GetItemQualityColor, q)
        if ok and type(r) == "number" then return r, g, b end
    end
    local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c then return c.r, c.g, c.b end
    return 0.9, 0.91, 0.92
end

local function Row(pg, i)
    local S = pg.S
    local r = CreateFrame("Button", nil, pg.list)
    r:SetHeight(ROW_H - 2)
    r:SetPoint("TOPLEFT", pg.list, "TOPLEFT", 8, -40 - (i - 1) * ROW_H)
    r:SetPoint("TOPRIGHT", pg.list, "TOPRIGHT", -8, -40 - (i - 1) * ROW_H)
    r.hl = r:CreateTexture(nil, "BACKGROUND")
    r.hl:SetAllPoints(r)
    S.Solid(r.hl, S.T.bg3, 0)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(24, 24)
    r.icon:SetPoint("LEFT", r, "LEFT", 4, 0)
    r.del = S.NewButton(r, "해제", "ghost", 48, 22)
    r.del:SetPoint("RIGHT", r, "RIGHT", -2, 0)
    r.del:SetScript("OnClick", function() if r.entry and DH.Batch then DH.Batch:RemoveEntry(r.entry) end end)
    r.count = S.Text(r, false, S.TYPE.bodyS, S.T.text2)
    r.count:SetPoint("RIGHT", r.del, "LEFT", -8, 0)
    r.count:SetJustifyH("RIGHT")
    r.next = S.Pill(r)
    r.next:SetPoint("RIGHT", r.count, "LEFT", -8, 0)
    S.SetPill(r.next, "다음", S.T.accent)
    r.name = S.Text(r, false, S.TYPE.body)
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
    r.name:SetPoint("RIGHT", r.next, "LEFT", -8, 0)
    if r.name.SetWordWrap then r.name:SetWordWrap(false) end
    r:SetScript("OnEnter", function(self)
        S.Solid(self.hl, S.T.bg3, 1)
        local e = self.entry
        if not e or not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if e.bag and e.slot then pcall(GameTooltip.SetBagItem, GameTooltip, e.bag, e.slot)
        elseif e.link then pcall(GameTooltip.SetHyperlink, GameTooltip, e.link) end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function(self)
        S.Solid(self.hl, S.T.bg3, 0)
        if GameTooltip then GameTooltip:Hide() end
    end)
    r:Hide()
    return r
end

local function Build(page, pg)
    local S = Skin()
    if not S then return end
    pg.S = S
    pg.offset = 0
    -- 왼쪽: 선택 목록 카드
    local list = S.Card(page)
    list:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    list:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -(RIGHT_W + 12), 0)
    pg.list = list
    pg.head = S.Text(list, true, S.TYPE.section, S.T.text)
    pg.head:SetPoint("TOPLEFT", list, "TOPLEFT", 12, -12)
    pg.head:SetText("선택한 아이템")
    pg.countPill = S.Pill(list)
    pg.countPill:SetPoint("LEFT", pg.head, "RIGHT", 8, 0)
    pg.pageText = S.Text(list, false, S.TYPE.caption, S.T.muted)
    pg.pageText:SetPoint("TOPRIGHT", list, "TOPRIGHT", -12, -14)
    pg.pageText:SetJustifyH("RIGHT")
    pg.rows = {}
    for i = 1, ROWS do pg.rows[i] = Row(pg, i) end
    pg.empty = S.Text(list, false, S.TYPE.body, S.T.muted)
    pg.empty:SetPoint("TOPLEFT", list, "TOPLEFT", 12, -48)
    pg.empty:SetPoint("TOPRIGHT", list, "TOPRIGHT", -12, -48)
    if pg.empty.SetWordWrap then pg.empty:SetWordWrap(true) end
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        local n = DH.Batch and DH.Batch:Count() or 0
        pg.offset = math.min(math.max(0, n - ROWS), math.max(0, pg.offset - (delta or 0)))
        P.Refresh(pg)
    end)

    -- 오른쪽: 진행 카드 + 단추
    local side = S.Card(page)
    side:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, 0)
    side:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
    side:SetWidth(RIGHT_W)
    pg.side = side
    local function Line(y, size, c)
        local fs = S.Text(side, false, size, c)
        fs:SetPoint("TOPLEFT", side, "TOPLEFT", 14, y)
        fs:SetWidth(RIGHT_W - 28)
        if fs.SetWordWrap then fs:SetWordWrap(true) end
        return fs
    end
    local t = Line(-12, S.TYPE.section, S.T.text)
    t:SetText("진행")
    pg.remain = Line(-40, S.TYPE.body, S.T.text)
    pg.done = Line(-62, S.TYPE.body, S.T.text)
    pg.status = Line(-90, S.TYPE.bodyS, S.T.text2)
    pg.status:SetHeight(48)
    if pg.status.SetJustifyV then pg.status:SetJustifyV("TOP") end

    local bw = RIGHT_W - 28
    pg.open = S.NewButton(side, "일괄 추출 창 열기", "primary", bw, S.SIZE.button)
    pg.open:SetPoint("TOPLEFT", side, "TOPLEFT", 14, -146)
    pg.open:SetScript("OnClick", function() P.OpenBatch() end)
    pg.selAll = S.NewButton(side, "추출 가능 전체 선택", "secondary", bw, S.SIZE.button)
    pg.selAll:SetPoint("TOPLEFT", pg.open, "BOTTOMLEFT", 0, -8)
    pg.selAll:SetScript("OnClick", function() if DH.Batch then DH.Batch:SelectAll() end end)
    pg.clear = S.NewButton(side, "전체 선택 해제", "secondary", bw, S.SIZE.button)
    pg.clear:SetPoint("TOPLEFT", pg.selAll, "BOTTOMLEFT", 0, -8)
    pg.clear:SetScript("OnClick", function() if DH.Batch then DH.Batch:ClearAll() end end)
    pg.help = S.Text(side, false, S.TYPE.caption, S.T.muted)
    pg.help:SetPoint("TOPLEFT", pg.clear, "BOTTOMLEFT", 0, -12)
    pg.help:SetWidth(bw)
    if pg.help.SetWordWrap then pg.help:SetWordWrap(true) end
    pg.help:SetText("추출 단추와 단축키는 게임 보안 규칙 때문에 가방 옆 작은 일괄 추출 창에 있습니다. "
        .. "그 창이 열려 있을 때 가방의 보라 테두리 아이템을 누르면 여기 목록에 들어옵니다.")

    pg.off = S.Text(page, false, S.TYPE.body, S.T.muted)
    pg.off:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -8)
    pg.off:SetWidth(460)
    if pg.off.SetWordWrap then pg.off:SetWordWrap(true) end
    pg.off:Hide()
end

-- 일괄 추출 창(보안 추출 단추) 열기: /dh와 같은 길. 이미 열려 있으면 그대로 둠
function P.OpenBatch()
    if not (DH.IsActive and DH:IsActive()) then
        if DH.Print and DH.OffText then DH:Print(DH:OffText()) end
        return
    end
    local ui = DH.UI
    if not (ui and ui.ToggleBatchWindow) then return end
    if ui.window and ui.window:IsShown() then return end
    ui:ToggleBatchWindow()
end

function P.Refresh(pg)
    if not (pg and pg.S) then return end
    local S = pg.S
    local active = DH.IsActive and DH:IsActive() and DH.Batch ~= nil
    pg.list:SetShown(active)
    pg.side:SetShown(active)
    pg.off:SetShown(not active)
    if not active then
        pg.off:SetText(DH.OffText and DH:OffText() or "마력 추출 도우미가 꺼져 있습니다.")
        return
    end
    local B = DH.Batch
    local list = B.list or {}
    local n = #list
    pg.offset = math.min(pg.offset or 0, math.max(0, n - ROWS))
    local nextE = n > 0 and B:GetNext() or nil
    for i = 1, ROWS do
        local r, e = pg.rows[i], list[pg.offset + i]
        r.entry = e
        if e then
            r.icon:SetTexture(e.icon)
            r.name:SetText(e.name or "")
            r.name:SetTextColor(QualityColor(e.quality))
            r.count:SetText((e.count or 1) .. "개")
            r.next:SetShown(e == nextE)
            r:Show()
        else
            r:Hide()
        end
    end
    S.SetPill(pg.countPill, n .. "개", n > 0 and S.T.accent or S.T.muted)
    pg.empty:SetShown(n == 0)
    pg.empty:SetText("고른 아이템이 없습니다. [일괄 추출 창 열기]를 누른 뒤 가방의 보라 테두리 아이템을 누르거나 [추출 가능 전체 선택]을 누르세요.")
    pg.pageText:SetText(n > ROWS and ("%d-%d / %d (휠로 넘김)"):format(pg.offset + 1, math.min(n, pg.offset + ROWS), n) or "")
    pg.remain:SetText(("남은 아이템 %d개"):format(n))
    pg.done:SetText(("추출 완료 %d개"):format(tonumber(B.completed) or 0))
    pg.status:SetText(B:GetStatusText() or "")
    local ui = DH.UI
    local open = ui and ui.window and ui.window:IsShown()
    pg.open:SetLabel(open and "일괄 추출 창이 열려 있음" or "일괄 추출 창 열기")
    pg.open:SetKind(open and "selected" or "primary")
    if pg.clear.SetEnabled then pg.clear:SetEnabled(n > 0) end
end

-- (1.6.0) 코어 공통 페이지 틀(0.5.0+, Get("Kit"))로 다시 그림 (AGENTS.md 0-0절, research/main_ui/14_PAGE_KIT.md 목록+상세형)
--   숫자 칸: 고른 아이템 · 추출 완료 · 다음 대상 / 도구줄 오른쪽 [일괄 추출 창 열기] / 목록 카드 머리 [추출 가능 전체 선택][전체 해제]
--   목록: 아이콘 + 이름(품질 색) + 수량 + "다음" 알약 · 상세: 고른 줄(수량·위치) + 진행 상태 글 + [목록에서 빼기]
--   보안 추출 단추는 지금처럼 가방 옆 일괄 추출 창에만 있습니다.
local function Kit()
    local ac = Core()
    if not (ac and type(ac.Get) == "function") then return nil end
    local ok, k = pcall(ac.Get, "Kit")
    return ok and type(k) == "table" and k or nil
end
P.Kit = Kit

local function KitBuild(page, pg)
    local K, S = Kit(), Skin()
    pg.S, pg.kit = S, true
    local L = K.ListDetail(page, {
        toolbar = true, stats = 3, listTitle = "선택한 아이템", detailTitle = "자세히", ratio = 0.58,
        list = { rowH = 40, rightW = 44, empty = "",
            onSelect = function(it) pg.sel = it.key P.Refresh(pg) end,
            onEnter = function(row, it)
                local e = it.entry
                if not e or not GameTooltip then return end
                GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
                if e.bag and e.slot then pcall(GameTooltip.SetBagItem, GameTooltip, e.bag, e.slot)
                elseif e.link then pcall(GameTooltip.SetHyperlink, GameTooltip, e.link) end
                GameTooltip:Show()
            end,
            onLeave = function() if GameTooltip then GameTooltip:Hide() end end },
    })
    pg.P = L
    pg.open = L.toolbar:SetPrimary("일괄 추출 창 열기", function() P.OpenBatch() P.Refresh(pg) end, 170)
    pg.clear = L.listCard:AddHeadButton("전체 해제", "secondary", 76, function() if DH.Batch then DH.Batch:ClearAll() end end)
    pg.selAll = L.listCard:AddHeadButton("추출 가능 전체 선택", "secondary", 132, function() if DH.Batch then DH.Batch:SelectAll() end end)
end

local function KitRefresh(pg)
    local S, L = pg.S, pg.P
    local T = S.T
    local active = DH.IsActive and DH:IsActive() and DH.Batch ~= nil
    pg.open:SetShown(active)
    pg.selAll:SetShown(active)
    pg.clear:SetShown(active)
    if not active then
        local why = DH.OffText and DH:OffText() or "마력 추출 도우미가 꺼져 있습니다."
        L.stats:Set(1, "고른 아이템", "-", "꺼져 있음", T.muted)
        L.stats:Set(2, "추출 완료", "-", "", T.muted)
        L.stats:Set(3, "다음 대상", "-", "", T.muted)
        L.list:SetEmpty(why)
        L.list:SetItems({})
        L.detail:ShowItem({ empty = why })
        pg.offText = why
        return
    end
    pg.offText = nil
    local B = DH.Batch
    local list = B.list or {}
    local nextE = #list > 0 and B:GetNext() or nil
    local total = 0
    for _, e in ipairs(list) do total = total + (tonumber(e.count) or 1) end
    L.stats:Set(1, "고른 아이템", tostring(#list), ("모두 %d개"):format(total), #list > 0 and T.text or T.muted)
    L.stats:Set(2, "추출 완료", tostring(tonumber(B.completed) or 0), "이번 접속", T.text)
    L.stats:Set(3, "다음 대상", nextE and (nextE.name or "?") or "-", nextE and "일괄 추출 창의 단추·단축키로 추출" or "고른 것 없음",
        nextE and T.accent or T.muted)
    local ui = DH.UI
    local open = ui and ui.window and ui.window:IsShown()
    pg.open:SetLabel(open and "일괄 추출 창이 열려 있음" or "일괄 추출 창 열기")
    pg.open:SetKind(open and "selected" or "primary")
    if pg.clear.SetEnabled then pg.clear:SetEnabled(#list > 0) end
    local items, selE = {}, nil
    for i, e in ipairs(list) do
        local key = (e.bag and e.slot) and (e.bag .. ":" .. e.slot) or (tostring(e.link or e.name) .. ":" .. i)
        local r, g, b = QualityColor(e.quality)
        items[#items + 1] = { key = key, entry = e, icon = e.icon, title = e.name or "?", color = { r, g, b },
            right = (e.count or 1) .. "개", pill = e == nextE and { "다음", T.accent } or nil }
        if key == pg.sel then selE = items[#items] end
    end
    L.list:SetEmpty("고른 아이템이 없습니다. [일괄 추출 창 열기]를 누른 뒤 가방의 보라 테두리 아이템을 누르거나 [추출 가능 전체 선택]을 누르세요.")
    if not selE then selE = items[1] end
    L.list.sel = selE and selE.key
    L.list:SetItems(items, true)
    pg.count = #items
    local help = "추출 단추와 단축키는 게임 보안 규칙 때문에 가방 옆 작은 일괄 추출 창에 있습니다. "
        .. "그 창이 열려 있을 때 가방의 보라 테두리 아이템을 누르면 여기 목록에 들어옵니다."
    local status = B:GetStatusText() or ""
    if not selE then
        L.detail:ShowItem({ empty = status ~= "" and (status .. "\n\n" .. help) or help })
        return
    end
    local e = selE.entry
    local kv = { { "수량", (e.count or 1) .. "개" }, { "순서", e == nextE and "다음 추출 대상" or "대기", e == nextE and T.accent or nil } }
    if e.bag and e.slot then kv[#kv + 1] = { "위치", ("가방 %d · 칸 %d"):format(e.bag, e.slot) } end
    L.detail:ShowItem({ title = selE.title, sub = status, kv = kv, text = help,
        buttons = { { "목록에서 빼기", "secondary", function() if DH.Batch then DH.Batch:RemoveEntry(e) end end, 120 } } })
end

local OldBuild, OldRefresh = Build, P.Refresh
Build = function(page, pg)
    if Kit() and Skin() then return KitBuild(page, pg) end
    return OldBuild(page, pg)
end
P.Refresh = function(pg)
    if pg and pg.kit then return KitRefresh(pg) end
    return OldRefresh(pg)
end

local registered = false
function P.Register()
    if registered then return true end
    local ac = Core()
    if not ac then return false end
    registered = ac.RegisterPage(PAGE_CAT, PAGE_ID, {
        title = "마력 추출",
        order = 40,
        module = "DisenchantHelper",
        build = function(page, pg) Build(page, pg) end,
        refresh = function(pg) P.Refresh(pg) end,
    }) == true
    if registered and DH.On then
        local function Dirty() if type(ac.MarkPageDirty) == "function" then pcall(ac.MarkPageDirty, PAGE_CAT, PAGE_ID) end end
        for _, m in ipairs({ "SELECTION_CHANGED", "BATCH_STATUS", "ITEM_DATA_READY", "ACTIVE_CHANGED" }) do DH:On(m, Dirty) end
    end
    return registered
end
