Config = {}

Config.Debug = false

-- ox_inventory に登録するアイテム名（install/ox_inventory_items.lua を参照）
Config.Items = {
    printKit = 'suimag_print_kit',   -- 指紋採取キット（1回で1個消費）
    printCard = 'suimag_print_card', -- 採取した指紋（metadata に案件ID・指紋ID）
    evidence = 'suimag_evidence',    -- 押収した証拠品（metadata に案件ID・手がかりID）
    lockpick = 'lockpick',           -- 既存のロックピックを使う想定。サーバーに合わせて変更
}

-- 受注ポイント：ベスプッチビーチのマスク屋前（test02 の既存座標と 25m 以上離した。高さと向きは実機で要確認）
-- 旧座標のレギオンスクエア (195.17, -933.77) は vzn-liars の NPC などと重なっていた
Config.ContractPoint = {
    coords = vec4(-1337.7, -1277.3, 4.9, 290.0),
    model = 'a_m_m_eastsa_02',
}

-- 情報屋：ベスプッチの Smoke on the Water 前（高さと向きは実機で要確認）
-- 旧座標のテキーラ・ラは店舗・セーフゾーンで、fr-noNpc が周囲の NPC を消すため使えない
Config.Broker = {
    coords = vec4(-1171.9, -1572.4, 4.66, 125.0),
    model = 'g_m_m_armboss_01',
    analyzePrice = 500,
}

Config.Case = {
    timeLimitMinutes = 60,
    interactDistance = 2.5, -- サーバー側で許す距離（座標＋余裕）
}

-- 熱：見つかると上がり、時間で下がる。PD への通報は一切しない
Config.Heat = {
    max = 100,
    refuseContractsAt = 80,   -- これ以上だと受注停止
    hardSkillCheckAt = 40,    -- これ以上だとスキルチェックが難しくなる（警備強化）
    decayPerTick = 5,
    decayTickMinutes = 10,
    breakinFail = 25,
    breakinWitness = 15,
    witnessChance = 25,       -- 成功時でも目撃される確率（%）
}

Config.Reputation = {
    perfect = 10,
    partial = 3,
    fail = -5,
    expired = -5,
}

-- 正解数ごとの報酬（現金）。3問中の正解数で決まる
Config.Rewards = {
    [0] = 0,
    [1] = 300,
    [2] = 900,
    [3] = 2500,
}

Config.BoardCommand = 'tantei'
