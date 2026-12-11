-- (1.2.0) 아제로스 비서 코어(AzerothCompanion)에 "연결"만 합니다.
--   · 코어가 없으면 아무것도 하지 않습니다. 이 애드온은 지금처럼 혼자 동작합니다.
--   · 코어가 있으면: 모듈 "DisenchantHelper"(옵션, 끌 수 없음 toggle = false), /비서 상태 줄 한 줄
--   · 끄기는 아직 지원하지 않습니다(기존 애드온 끄기는 나중에 한꺼번에, 2026-12-05 사용자 결정). 코어 설정 창에 [항상]으로 보입니다.
--   · 코어는 PLAYER_LOGIN 때 찾습니다(로드 순서에 기대지 않음). 상태 줄은 저장 자료를 읽기만 합니다.
--   · 새 전역·새 저장 칸은 만들지 않습니다. 모든 코어 호출은 pcall.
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
    return { string.format("마력 추출 도우미 %s: 추출 제외 아이템 %d개", version(), n) }
end

-- (1.3.0) 비서 창(코어 0.2.0): [열기] = 일괄 추출 창(/dh 와 같음). 마법부여가 없으면 /dh 와 같은 안내만.
--   일괄 추출 창에는 보안 시전 단추가 있어 전투 중에는 열지 않습니다(openInCombat = false, 코어가 안내).
local function openMain()
    if type(NS) ~= "table" then return end
    if NS.IsActive and not NS:IsActive() then
        if NS.Print then NS:Print("마법부여를 배우지 않은 캐릭터라 꺼져 있습니다. 마법부여를 배우면 자동으로 켜집니다.") end
        return
    end
    if NS.UI and NS.UI.ToggleBatchWindow then NS.UI:ToggleBatchWindow() end
end

local function connect()
    local ac = core()
    if not ac then return end
    pcall(ac.RegisterModule, ADDON, {
        title = "마력 추출 도우미",
        kind = "option",
        addon = ADDON,
        toggle = false, -- 끄기 미지원: 설정 창에 [항상] (코어 0.1.4)
        open = openMain, -- (1.3.0) 코어 0.2.0 비서 창 [열기]. 옛 코어는 이 칸을 무시
        openInCombat = false,
        slash = "/dh, /마추",
    })
    if type(ac.AddStatus) == "function" then pcall(ac.AddStatus, ADDON, statusLines, 83) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    pcall(connect)
end)

-- 시험용
if type(NS) == "table" then NS.CompanionStatus = statusLines end
