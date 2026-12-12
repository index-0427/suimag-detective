-- 評判と熱の保存。オンライン中はメモリに持ち、変わったら DB に書く

Profile = {}

local cache = {}

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function Profile.get(citizenid)
    local p = cache[citizenid]
    if p then return p end
    local row = MySQL.single.await('SELECT reputation, heat FROM suimag_detective_profiles WHERE citizenid = ?', { citizenid })
    p = { reputation = row and row.reputation or 0, heat = row and row.heat or 0 }
    cache[citizenid] = p
    return p
end

local function save(citizenid, p)
    MySQL.insert('INSERT INTO suimag_detective_profiles (citizenid, reputation, heat) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE reputation = VALUES(reputation), heat = VALUES(heat)', {
        citizenid, p.reputation, p.heat,
    })
end

function Profile.addHeat(citizenid, amount)
    local p = Profile.get(citizenid)
    p.heat = clamp(p.heat + amount, 0, Config.Heat.max)
    save(citizenid, p)
    return p.heat
end

function Profile.addReputation(citizenid, amount)
    local p = Profile.get(citizenid)
    p.reputation = clamp(p.reputation + amount, 0, 100)
    save(citizenid, p)
    return p.reputation
end

function Profile.drop(citizenid)
    cache[citizenid] = nil
end

-- 熱は時間で冷める（オンライン中のプレイヤーだけ）
CreateThread(function()
    while true do
        Wait(Config.Heat.decayTickMinutes * 60000)
        for citizenid, p in pairs(cache) do
            if p.heat > 0 then
                p.heat = clamp(p.heat - Config.Heat.decayPerTick, 0, Config.Heat.max)
                save(citizenid, p)
            end
        end
    end
end)
