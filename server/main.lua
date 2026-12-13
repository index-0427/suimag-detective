-- 案件の進行はすべてサーバーで判定する。クライアントは表示と入力だけ

local RES = GetCurrentResourceName()
local active = {} -- citizenid -> 案件インスタンス

local function notify(src, text, kind)
    TriggerClientEvent('ox_lib:notify', src, { title = L.name, description = text, type = kind or 'inform' })
end

local function getPlayer(src)
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return nil end
    return player, player.PlayerData.citizenid
end

local function addCards(inst, cards)
    local added = {}
    for _, card in ipairs(cards or {}) do
        if not inst.known[card.id] then
            inst.known[card.id] = true
            inst.cards[#inst.cards + 1] = card
            added[#added + 1] = card
        end
    end
    return added
end

local function isNear(src, coords)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    return #(GetEntityCoords(ped) - coords) <= Config.Case.interactDistance
end

-- クライアントに見せてよい情報だけを組み立てる（answer は含めない）
local function publicView(inst)
    local case = Cases[inst.caseId]
    local clues, breakins, questions = {}, {}, {}
    for _, c in ipairs(case.clues) do
        clues[#clues + 1] = { id = c.id, label = c.label, kind = c.kind, coords = c.coords, done = inst.done[c.id] == true }
    end
    for id, b in pairs(case.breakins) do
        breakins[#breakins + 1] = {
            id = id, label = b.label, coords = b.coords,
            unlocked = inst.unlocked[id] == true, opened = inst.opened[id] == true, searched = inst.searched[id] == true,
        }
    end
    for _, q in ipairs(case.questions) do
        questions[#questions + 1] = { id = q.id, label = q.label, options = q.options }
    end
    local info = {}
    for _, b in ipairs(case.brokerInfo) do
        info[#info + 1] = { id = b.id, label = b.label, price = b.price, bought = inst.bought[b.id] == true }
    end
    return {
        caseId = inst.caseId,
        title = case.title,
        summary = case.summary,
        client = case.client,
        secondsLeft = math.max(0, inst.expiresAt - os.time()),
        clues = clues,
        breakins = breakins,
        questions = questions,
        brokerInfo = info,
        cards = inst.cards,
        board = inst.board,
    }
end

local function findInstance(src)
    local _, citizenid = getPlayer(src)
    if not citizenid then return nil end
    local inst = active[citizenid]
    if inst then inst.src = src end
    return inst, citizenid
end

-- 案件に紐づくアイテム（指紋カード・証拠品）を回収する
local function removeCaseItems(src, caseId)
    for _, name in ipairs({ Config.Items.printCard, Config.Items.evidence }) do
        local slots = exports.ox_inventory:Search(src, 'slots', name) or {}
        for _, slot in pairs(slots) do
            if slot.metadata and slot.metadata.caseId == caseId then
                exports.ox_inventory:RemoveItem(src, name, slot.count, nil, slot.slot)
            end
        end
    end
end

local function pickCase()
    local ids = {}
    for id in pairs(Cases) do ids[#ids + 1] = id end
    if #ids == 0 then return nil end
    return ids[math.random(#ids)]
end

lib.callback.register('suimag-detective:server:getState', function(src)
    local inst = findInstance(src)
    return inst and publicView(inst) or nil
end)

lib.callback.register('suimag-detective:server:getProfile', function(src)
    local _, citizenid = getPlayer(src)
    if not citizenid then return nil end
    return Profile.get(citizenid)
end)

lib.callback.register('suimag-detective:server:takeContract', function(src)
    local _, citizenid = getPlayer(src)
    if not citizenid then return false end
    if active[citizenid] then return false, L.contract_busy end
    local profile = Profile.get(citizenid)
    if profile.heat >= Config.Heat.refuseContractsAt then return false, L.contract_too_hot end
    local caseId = pickCase()
    if not caseId then return false, L.contract_none end
    local case = Cases[caseId]

    local inst = {
        caseId = caseId,
        src = src,
        expiresAt = os.time() + Config.Case.timeLimitMinutes * 60,
        known = {}, cards = {}, done = {}, unlocked = {}, opened = {}, searched = {}, bought = {},
        board = { positions = {}, links = {} },
    }
    for id, b in pairs(case.breakins) do
        if b.unlockedAtStart then inst.unlocked[id] = true end
    end
    addCards(inst, case.initialCards)
    active[citizenid] = inst
    return true, publicView(inst)
end)

lib.callback.register('suimag-detective:server:investigate', function(src, clueId)
    local inst = findInstance(src)
    if not inst then return false, L.no_case end
    local case = Cases[inst.caseId]
    local clue
    for _, c in ipairs(case.clues) do
        if c.id == clueId then clue = c break end
    end
    if not clue then return false end
    if inst.done[clue.id] then return false, L.already end
    if not isNear(src, clue.coords) then return false, L.too_far end

    -- test02 の ox_inventory はグリッド版。マスに空きがないと AddItem が失敗するので、先に確かめる
    if clue.kind == 'print' then
        if exports.ox_inventory:GetItemCount(src, Config.Items.printKit) < 1 then
            return false, L.need_item:format('指紋採取キット')
        end
        local meta = {
            caseId = inst.caseId, printId = clue.printId, analyzed = false,
            label = '指紋カード（未鑑定）', description = clue.card.title,
        }
        if not exports.ox_inventory:CanCarryItem(src, Config.Items.printCard, 1, meta) then
            return false, L.inv_full
        end
        if not exports.ox_inventory:RemoveItem(src, Config.Items.printKit, 1) then
            return false, L.need_item:format('指紋採取キット')
        end
        if not exports.ox_inventory:AddItem(src, Config.Items.printCard, 1, meta) then
            exports.ox_inventory:AddItem(src, Config.Items.printKit, 1) -- キットを返す
            return false, L.inv_full
        end
    elseif clue.kind == 'evidence' then
        local meta = {
            caseId = inst.caseId, clueId = clue.id,
            label = clue.card.title, description = clue.card.text,
        }
        if not exports.ox_inventory:CanCarryItem(src, Config.Items.evidence, 1, meta)
            or not exports.ox_inventory:AddItem(src, Config.Items.evidence, 1, meta) then
            return false, L.inv_full
        end
    end

    inst.done[clue.id] = true
    addCards(inst, { clue.card })
    return true, publicView(inst), clue.card.title
end)

-- skillOk はクライアントのスキルチェック結果。失敗でも熱が上がるだけなので、偽っても得は小さい
lib.callback.register('suimag-detective:server:breakin', function(src, breakinId, skillOk)
    local inst, citizenid = findInstance(src)
    if not inst then return false, L.no_case end
    local b = Cases[inst.caseId].breakins[breakinId]
    if not b then return false end
    if not inst.unlocked[breakinId] then return false, L.breakin_locked end
    if inst.opened[breakinId] then return true, publicView(inst) end
    if not isNear(src, b.coords) then return false, L.too_far end
    if exports.ox_inventory:GetItemCount(src, Config.Items.lockpick) < 1 then
        return false, L.need_item:format('ロックピック')
    end

    if not skillOk then
        Profile.addHeat(citizenid, Config.Heat.breakinFail)
        return false, L.breakin_fail
    end

    inst.opened[breakinId] = true
    local seen = math.random(100) <= Config.Heat.witnessChance
    if seen then
        Profile.addHeat(citizenid, Config.Heat.breakinWitness)
        notify(src, L.breakin_seen, 'warning')
    end
    return true, publicView(inst)
end)

lib.callback.register('suimag-detective:server:searchBreakin', function(src, breakinId)
    local inst = findInstance(src)
    if not inst then return false, L.no_case end
    local b = Cases[inst.caseId].breakins[breakinId]
    if not b or not inst.opened[breakinId] then return false end
    if inst.searched[breakinId] then return false, L.already end
    if not isNear(src, b.coords) then return false, L.too_far end
    inst.searched[breakinId] = true
    local added = addCards(inst, b.cards)
    return true, publicView(inst), #added
end)

lib.callback.register('suimag-detective:server:brokerBuy', function(src, infoId)
    local inst = findInstance(src)
    if not inst then return false, L.no_case end
    local info
    for _, b in ipairs(Cases[inst.caseId].brokerInfo) do
        if b.id == infoId then info = b break end
    end
    if not info then return false end
    if inst.bought[info.id] then return false, L.already end
    if not isNear(src, Config.Broker.coords.xyz) then return false, L.too_far end
    local player = getPlayer(src)
    if not player.Functions.RemoveMoney('cash', info.price, 'suimag-detective-broker') then
        return false, L.broker_no_money
    end
    inst.bought[info.id] = true
    addCards(inst, info.cards)
    if info.unlock then inst.unlocked[info.unlock] = true end
    return true, publicView(inst)
end)

lib.callback.register('suimag-detective:server:brokerAnalyze', function(src)
    local inst = findInstance(src)
    if not inst then return false, L.no_case end
    if not isNear(src, Config.Broker.coords.xyz) then return false, L.too_far end
    local case = Cases[inst.caseId]

    local target
    for _, slot in pairs(exports.ox_inventory:Search(src, 'slots', Config.Items.printCard) or {}) do
        local m = slot.metadata
        if m and m.caseId == inst.caseId and not m.analyzed and case.prints[m.printId] then
            target = slot
            break
        end
    end
    if not target then return false, L.broker_no_print end

    local player = getPlayer(src)
    if not player.Functions.RemoveMoney('cash', Config.Broker.analyzePrice, 'suimag-detective-analyze') then
        return false, L.broker_no_money
    end

    local owner = case.prints[target.metadata.printId]
    local meta = target.metadata
    meta.analyzed = true
    meta.label = ('指紋カード：%s'):format(owner.name)
    exports.ox_inventory:SetMetadata(src, target.slot, meta)
    addCards(inst, { owner.card })
    if owner.unlock then inst.unlocked[owner.unlock] = true end
    return true, publicView(inst), owner.name
end)

lib.callback.register('suimag-detective:server:saveBoard', function(src, board)
    local inst = findInstance(src)
    if not inst or type(board) ~= 'table' then return false end
    local positions, links = {}, {}
    if type(board.positions) == 'table' then
        for id, pos in pairs(board.positions) do
            if inst.known[id] and type(pos) == 'table' and tonumber(pos.x) and tonumber(pos.y) then
                positions[id] = { x = tonumber(pos.x), y = tonumber(pos.y) }
            end
        end
    end
    if type(board.links) == 'table' then
        for i, link in ipairs(board.links) do
            if i > 100 then break end
            if type(link) == 'table' and inst.known[link.a] and inst.known[link.b] then
                links[#links + 1] = { a = link.a, b = link.b, label = tostring(link.label or ''):sub(1, 40) }
            end
        end
    end
    inst.board = { positions = positions, links = links }
    return true
end)

lib.callback.register('suimag-detective:server:submit', function(src, answers)
    local inst, citizenid = findInstance(src)
    if not inst then return false, L.no_case end
    if type(answers) ~= 'table' then return false end
    local case = Cases[inst.caseId]

    local correct = 0
    for _, q in ipairs(case.questions) do
        if answers[q.id] == q.answer then correct = correct + 1 end
    end
    local total = #case.questions
    local reward = Config.Rewards[correct] or 0
    if reward > 0 then
        local player = getPlayer(src)
        player.Functions.AddMoney('cash', reward, 'suimag-detective-reward')
    end
    if correct == total then
        Profile.addReputation(citizenid, Config.Reputation.perfect)
    elseif correct > 0 then
        Profile.addReputation(citizenid, Config.Reputation.partial)
    else
        Profile.addReputation(citizenid, Config.Reputation.fail)
    end

    removeCaseItems(src, inst.caseId)
    active[citizenid] = nil
    return true, { correct = correct, total = total, reward = reward }
end)

lib.callback.register('suimag-detective:server:abandon', function(src)
    local inst, citizenid = findInstance(src)
    if not inst then return false end
    removeCaseItems(src, inst.caseId)
    active[citizenid] = nil
    Profile.addReputation(citizenid, Config.Reputation.expired)
    return true
end)

-- 期限切れの案件を片付ける
CreateThread(function()
    while true do
        Wait(30000)
        local now = os.time()
        for citizenid, inst in pairs(active) do
            if now >= inst.expiresAt then
                active[citizenid] = nil
                Profile.addReputation(citizenid, Config.Reputation.expired)
                if inst.src and GetPlayerName(inst.src) then
                    removeCaseItems(inst.src, inst.caseId)
                    notify(inst.src, L.case_expired, 'error')
                    TriggerClientEvent('suimag-detective:client:caseEnded', inst.src)
                end
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    for citizenid, inst in pairs(active) do
        if inst.src == src then
            inst.src = nil
            Profile.drop(citizenid)
        end
    end
end)

if Config.Debug then
    lib.print.info(('%s loaded with %d case(s)'):format(RES, (function() local n = 0 for _ in pairs(Cases) do n = n + 1 end return n end)()))
end
