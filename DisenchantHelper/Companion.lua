-- (1.2.0) 아제로스 비서 코어(AzerothCompanion)에 "연결"만 합니다.
--   · 코어가 없으면 아무것도 하지 않습니다. 이 애드온은 지금처럼 혼자 동작합니다.
--   · 코어가 있으면: 모듈 "DisenchantHelper"(옵션), /비서 상태 줄 한 줄
--   · (1.4.0) 모듈 끔 = 기능도 쉼. DH.companionOff = true → DH:IsActive()가 거짓(마법부여가 없는 것과 같은 길)이 되고
--     ACTIVE_CHANGED로 테두리·툴팁·가방 단추·경매장 필터·단축키 추출이 꺼집니다. 저장 자료(DisenchantHelperDB)는 그대로.
--     코어가 없으면 끌 방법이 없으니 항상 켜져 있습니다.
--   · 코어는 PLAYER_LOGIN 때 찾습니다(로드 순서에 기대지 않음). 상태 줄은 저장 자료를 읽기만 합니다.
--   · 새 전역·새 저장 칸은 만들지 않습니다. 모든 코어 호출은 pcall.
--   · (1.5.0) 코어 0.4.1+면 아이템 › 마력 추출 페이지도 등록합니다(MainPage.lua, 선택 목록만).
local ADDON, NS = ...

local function core()
    local ac = rawget(_G, "AzerothCompanion")
    if type(ac) ~= "table" or type(ac.version) ~= "number" or ac.version < 1 then return nil end
    if type(ac.RegisterModule) ~= "function" then return nil end
    return ac
end

local function plain(v)
    local f = rawget(_G, "issecretvalue")
    if type(f) == "function" then
        local ok, s = pcall(f, v)
        if not ok or s then return nil end
    end
    return v
end

local function version()
    local f = (C_AddOns and C_AddOns.GetAddOnMetadata) or rawget(_G, "GetAddOnMetadata")
    local ok, v = pcall(f, ADDON, "Version")
    v = ok and plain(v)
    return type(v) == "string" and v or "?"
end

-- /비서 상태 줄: 추출 제외로 정한 아이템 수
local function statusLines()
    local db = rawget(_G, "DisenchantHelperDB")
    local n = 0
    if type(db) == "table" and type(db.excluded) == "table" then
        for _ in pairs(db.excluded) do n = n + 1 end
    end
    return { string.format("마력 추출 도우미 %s: 추출 제외 아이템 %d개%s", version(), n,
        NS.companionOff and " (꺼짐: 기능 쉬는 중)" or "") }
end

-- (1.3.0) 비서 창(코어 0.2.0): [열기] = 일괄 추출 창(/dh 와 같음). 마법부여가 없으면 /dh 와 같은 안내만.
--   일괄 추출 창에는 보안 시전 단추가 있어 전투 중에는 열지 않습니다(openInCombat = false, 코어가 안내).
local function openMain()
    if type(NS) ~= "table" then return end
    if NS.IsActive and not NS:IsActive() then
        if NS.Print then
            NS:Print(NS.OffText and NS:OffText() or "마법부여를 배우지 않은 캐릭터라 꺼져 있습니다. 마법부여를 배우면 자동으로 켜집니다.")
        end
        return
    end
    if NS.UI and NS.UI.ToggleBatchWindow then NS.UI:ToggleBatchWindow() end
end

-- (1.4.0) 켬·끔 바꾸기: 바뀔 때만 ACTIVE_CHANGED를 알립니다(마법부여를 배울 때와 같은 흐름)
local function setOff(off)
    if type(NS) ~= "table" then return end
    off = off and true or nil
    if NS.companionOff == off then return end
    NS.companionOff = off
    if NS.Fire then pcall(NS.Fire, NS, "ACTIVE_CHANGED") end
end

local function connect()
    local ac = core()
    if not ac then return end
    pcall(ac.RegisterModule, ADDON, {
        title = "마력 추출 도우미",
        kind = "option",
        addon = ADDON,
        onEnable = function() setOff(false) end, -- (1.4.0)
        onDisable = function() setOff(true) end,
        open = openMain, -- (1.3.0) 코어 0.2.0 비서 창 [열기]. 옛 코어는 이 칸을 무시
        openInCombat = false,
        slash = "/dh, /마추",
    })
    -- 코어는 접속 때 꺼진 모듈의 onDisable을 부르지 않으므로 여기서 직접 확인
    if type(ac.IsEnabled) == "function" then
        local okE, on = pcall(ac.IsEnabled, ADDON)
        if okE and on == false then setOff(true) end
    end
    if type(ac.AddStatus) == "function" then pcall(ac.AddStatus, ADDON, statusLines, 83) end
    -- (1.5.0) 코어 0.4.1+: 아이템 › 마력 추출 페이지(선택 목록만, 추출 단추는 일괄 추출 창). MainPage.lua
    if type(NS) == "table" and NS.MainPage and NS.MainPage.Register then pcall(NS.MainPage.Register) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    pcall(connect)
end)

-- 시험용
if type(NS) == "table" then NS.CompanionStatus = statusLines; NS.CompanionSetOff = setOff end
