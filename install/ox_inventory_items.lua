-- ox_inventory/data/items.lua の return { ... } の中に追記する
-- 画像は ox_inventory/web/images/<アイテム名>.png に置く（無くても動く）

['suimag_print_kit'] = {
    label = '指紋採取キット',
    weight = 200,
    stack = true,
    close = true,
    description = '粉とテープ。1回の採取で1つ使う。',
},

['suimag_print_card'] = {
    label = '指紋カード',
    weight = 10,
    stack = false,
    close = true,
    description = '採取した指紋。情報屋で鑑定できる。',
},

['suimag_evidence'] = {
    label = '証拠品',
    weight = 100,
    stack = false,
    close = true,
    description = '現場から持ち帰った物。',
},

-- ロックピックはサーバー既存の 'lockpick' を使う想定（config.lua の Config.Items.lockpick で変更可）
