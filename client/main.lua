-- 受注、現場の手がかり、不法侵入、情報屋。判定はすべてサーバーに任せる

State = { view = nil }

local zones = {}
local blips = {}
local peds = {}

local function notify(text, kind)
    lib.notify({ title = L.name, description = text, type = kind or 'inform' })
end

local function clearWorld()
    for _, id in ipairs(zones) do exports.ox_target:removeZone(id) end
    for _, b in ipairs(blips) do RemoveBlip(b) end
    zones, blips = {}, {}
end

local function addBlip(coords, sprite, colour, label)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, sprite)
    SetBlipColour(blip, colour)
    SetBlipScale(blip, 0.8)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(label)
    EndTextCommandSetBlipName(blip)
    blips[#blips + 1] = blip
end

local applyView -- 下で定義

local function investigate(clue)
    if not lib.progressCircle({
        duration = 4000, label = clue.label, canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'amb@prop_human_bum_bin@idle_b', clip = 'idle_d' },
    }) then return end
    local ok, result, title = lib.callback.await('suimag-detective:server:investigate', false, clue.id)
    if not ok then
        if result then notify(result, 'error') end
        return
    end
    if clue.kind == 'print' then notify(L.print_taken, 'success') end
    notify(L.clue_found:format(title), 'success')
    applyView(result)
end

local function breakin(b)
    local profile = lib.callback.await('suimag-detective:server:getProfile', false) or { heat = 0 }
    local hard = profile.heat >= Config.Heat.hardSkillCheckAt
    local difficulty = hard and { 'medium', 'medium', 'hard' } or { 'easy', 'medium' }
    local skillOk = lib.skillCheck(difficulty, { 'w', 'a', 's', 'd' })
    local ok, result = lib.callback.await('suimag-detective:server:breakin', false, b.id, skillOk)
    if not ok then
        if result then notify(result, 'error') end
        return
    end
    applyView(result)
end

local function searchBreakin(b)
    if not lib.progressCircle({
        duration = 8000, label = L.breakin_search, canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'anim@gangops@facility@servers@bodysearch@', clip = 'player_search' },
    }) then return end
    local ok, result, count = lib.callback.await('suimag-detective:server:searchBreakin', false, b.id)
    if not ok then
        if result then notify(result, 'error') end
        return
    end
    notify(L.clue_found:format(('%d 件'):format(count or 0)), 'success')
    applyView(result)
end

local function buildWorld(view)
    clearWorld()
    if not view then return end

    for _, clue in ipairs(view.clues) do
        if not clue.done then
            zones[#zones + 1] = exports.ox_target:addSphereZone({
                coords = clue.coords, radius = 0.8, debug = Config.Debug,
                options = { {
                    name = 'suimag_clue_' .. clue.id, label = clue.label, icon = 'fa-solid fa-magnifying-glass', distance = 2.0,
                    items = (clue.kind == 'print' or clue.kind == 'evidence') and Config.Kit.item or nil,
                    onSelect = function() investigate(clue) end,
                } },
            })
        end
    end
    if view.clues[1] then addBlip(view.clues[1].coords, 458, 5, view.title) end

    for _, b in ipairs(view.breakins) do
        if b.unlocked and not b.searched then
            local option
            if not b.opened then
                option = {
                    name = 'suimag_breakin_' .. b.id, label = L.breakin_label, icon = 'fa-solid fa-key', distance = 2.0,
                    items = Config.Kit.item,
                    onSelect = function() breakin(b) end,
                }
            else
                option = {
                    name = 'suimag_search_' .. b.id, label = L.breakin_search, icon = 'fa-solid fa-box-open', distance = 2.0,
                    onSelect = function() searchBreakin(b) end,
                }
            end
            zones[#zones + 1] = exports.ox_target:addSphereZone({
                coords = b.coords, radius = 1.0, debug = Config.Debug, options = { option },
            })
            addBlip(b.coords, 40, 1, b.label)
        end
    end
end

applyView = function(view)
    State.view = view
    buildWorld(view)
    if Board and Board.isOpen() then Board.refresh(view) end
end

local function endCase()
    State.view = nil
    clearWorld()
    if Board then Board.close() end
end

RegisterNetEvent('suimag-detective:client:caseEnded', endCase)

function SubmitAnswers(answers)
    local ok, result = lib.callback.await('suimag-detective:server:submit', false, answers)
    if not ok then
        if result then notify(result, 'error') end
        return
    end
    endCase()
    notify(L.submit_result:format(result.correct, result.total, result.reward), result.correct == result.total and 'success' or 'inform')
end

-- 受注ポイント
local function openContractMenu()
    if State.view then
        local v = State.view
        lib.registerContext({
            id = 'suimag_contract_active', title = L.contract_title,
            options = {
                { title = v.title, description = ('%s\n残り %d 分'):format(v.summary, math.floor(v.secondsLeft / 60)), readOnly = true },
                { title = L.board_open, icon = 'fa-solid fa-chalkboard', onSelect = function() Board.open(State.view) end },
                {
                    title = L.case_abandon, icon = 'fa-solid fa-xmark',
                    onSelect = function()
                        if lib.callback.await('suimag-detective:server:abandon', false) then
                            endCase()
                            notify(L.case_abandoned)
                        end
                    end,
                },
            },
        })
        lib.showContext('suimag_contract_active')
        return
    end

    local ok, result = lib.callback.await('suimag-detective:server:takeContract', false)
    if not ok then
        notify(result or L.contract_none, 'error')
        return
    end
    applyView(result)
    lib.alertDialog({ header = result.title, content = ('**%s**\n\n%s'):format(result.client, result.summary), centered = true })
    notify(L.contract_taken:format(result.title), 'success')
end

-- 情報屋
local function openBrokerMenu()
    local v = State.view
    local options = {
        {
            title = L.kit_buy:format(Config.Kit.price), icon = 'fa-solid fa-briefcase',
            onSelect = function()
                local ok, result = lib.callback.await('suimag-detective:server:buyKit', false)
                if not ok then
                    if result then notify(result, 'error') end
                    return
                end
                notify(L.kit_bought, 'success')
            end,
        },
    }
    if not v then
        lib.registerContext({ id = 'suimag_broker', title = L.broker_title, options = options })
        lib.showContext('suimag_broker')
        return
    end
    for _, info in ipairs(v.brokerInfo) do
        if not info.bought then
            options[#options + 1] = {
                title = info.label, description = ('$%d'):format(info.price), icon = 'fa-solid fa-comment-dollar',
                onSelect = function()
                    local ok, result = lib.callback.await('suimag-detective:server:brokerBuy', false, info.id)
                    if not ok then
                        if result then notify(result, 'error') end
                        return
                    end
                    notify(L.broker_bought, 'success')
                    applyView(result)
                end,
            }
        end
    end
    options[#options + 1] = {
        title = L.broker_analyze:format(Config.Broker.analyzePrice), icon = 'fa-solid fa-fingerprint',
        onSelect = function()
            local ok, result, name = lib.callback.await('suimag-detective:server:brokerAnalyze', false)
            if not ok then
                if result then notify(result, 'error') end
                return
            end
            notify(L.broker_analyzed:format(name), 'success')
            applyView(result)
        end,
    }
    lib.registerContext({ id = 'suimag_broker', title = L.broker_title, options = options })
    lib.showContext('suimag_broker')
end

local function spawnPed(model, coords)
    lib.requestModel(model)
    local ped = CreatePed(4, joaat(model), coords.x, coords.y, coords.z - 1.0, coords.w, false, true)
    SetModelAsNoLongerNeeded(joaat(model))
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    peds[#peds + 1] = ped
    return ped
end

local function setupNpcs()
    local contractPed = spawnPed(Config.ContractPoint.model, Config.ContractPoint.coords)
    exports.ox_target:addLocalEntity(contractPed, { {
        name = 'suimag_contract', label = L.contract_label, icon = 'fa-solid fa-user-secret', distance = 2.0,
        onSelect = openContractMenu,
    } })
    local brokerPed = spawnPed(Config.Broker.model, Config.Broker.coords)
    exports.ox_target:addLocalEntity(brokerPed, { {
        name = 'suimag_broker', label = L.broker_label, icon = 'fa-solid fa-mask', distance = 2.0,
        onSelect = openBrokerMenu,
    } })
end

local function restore()
    local view = lib.callback.await('suimag-detective:server:getState', false)
    if view then applyView(view) end
end

local function openBoard()
    if not State.view then
        notify(L.no_case, 'error')
        return
    end
    Board.open(State.view)
end

RegisterCommand(Config.BoardCommand, openBoard, false)

-- 調査キットをインベントリから使うと証拠ボードが開く（ox_inventory の client.export から呼ばれる）
exports('useKit', function()
    openBoard()
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', restore)

AddEventHandler('onClientResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    setupNpcs()
    if LocalPlayer.state.isLoggedIn then restore() end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    clearWorld()
    for _, ped in ipairs(peds) do DeleteEntity(ped) end
end)
