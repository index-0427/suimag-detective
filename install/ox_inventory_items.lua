-- ox_inventory/data/items.lua の return { ... } の中に追記する
-- 画像は ox_inventory/web/images/suimag_investigation_kit.png に置く（無くても動く）
-- この副業で使うアイテムはこれ1つだけ。指紋採取・証拠品の回収・ドアの解錠に使い、減らない

['suimag_investigation_kit'] = {
    label = '調査キット',
    weight = 800,
    stack = false,
    close = true,
    consume = 0,
    width = 2,
    height = 1,
    description = '指紋の粉とテープ、証拠袋、解錠ツールが入ったケース。使うと証拠ボードを開く。',
    client = {
        export = 'suimag-detective.useKit',
    },
},
