-- 案件テンプレート：形見の懐中時計
-- 真相（answer）はサーバーだけが持つ。クライアントには公開用の情報だけを送る
-- 座標はすべて仮。実機で要調整

Cases = Cases or {}

Cases.heirloom_watch = {
    id = 'heirloom_watch',
    title = '形見の懐中時計',
    summary = '亡き父の懐中時計が家から消えた。警察には言えない事情がある。犯人と時計の在りか、どうやって盗まれたかを突き止めてほしい。',
    client = 'マルタ・ベローズ（依頼人）',

    -- 受注した瞬間にボードへ並ぶカード
    initialCards = {
        { id = 'client', type = 'person', title = 'マルタ・ベローズ', text = '依頼人。グローブ通りの家に一人暮らし。' },
        { id = 'watch', type = 'item', title = '銀の懐中時計', text = '亡き父の形見。蓋の裏に頭文字の刻印。' },
        { id = 'scene', type = 'place', title = 'ベローズ宅', text = '事件現場。三日前の夜に気づいた。' },
        { id = 's1', type = 'person', title = 'ドナ・ペック', text = '週一で来る清掃業者。' },
        { id = 's2', type = 'person', title = 'レイ・ハスキン', text = '依頼人の甥。最近金に困っているらしい。' },
        { id = 's3', type = 'person', title = 'ガス・モリノ', text = '近所の便利屋。庭仕事を頼まれていた。' },
    },

    -- 推理の提出で選ぶ問い。answer は正解の option id
    questions = {
        {
            id = 'culprit', label = '犯人は誰か', answer = 's2',
            options = {
                { id = 's1', label = 'ドナ・ペック' },
                { id = 's2', label = 'レイ・ハスキン' },
                { id = 's3', label = 'ガス・モリノ' },
            },
        },
        {
            id = 'location', label = '時計はどこにあるか', answer = 'l2',
            options = {
                { id = 'l1', label = '犯人の部屋' },
                { id = 'l2', label = '港の貸し倉庫' },
                { id = 'l3', label = '質屋の裏口' },
            },
        },
        {
            id = 'method', label = 'どうやって入ったか', answer = 'm1',
            options = {
                { id = 'm1', label = '合鍵で正面から' },
                { id = 'm2', label = '裏窓をこじ開けた' },
                { id = 'm3', label = '配達員を装った' },
            },
        },
    },

    -- 現場の手がかり。kind = 'look'（見るだけ）/'print'（調査キットで指紋を採る）/'evidence'（調査キットで証拠品を回収する）
    clues = {
        {
            id = 'door', label = '玄関ドアの指紋を採る', kind = 'print', printId = 'p_haskin',
            coords = vec3(-14.1, -1441.2, 31.1),
            card = { id = 'print_door', type = 'note', title = '玄関ドアの指紋', text = '未鑑定。ドアノブの内側から採れた。' },
        },
        {
            id = 'keybowl', label = '玄関の鍵入れを見る', kind = 'look',
            coords = vec3(-13.4, -1442.6, 31.1),
            card = { id = 'key_missing', type = 'note', title = '合鍵が1本ない', text = '依頼人いわく、合鍵は親族にしか場所を教えていない。' },
        },
        {
            id = 'window', label = '裏窓を調べる', kind = 'look',
            coords = vec3(-16.6, -1436.4, 31.1),
            card = { id = 'window_intact', type = 'note', title = '裏窓に傷はない', text = 'こじ開けた跡も、割った跡もない。' },
        },
        {
            id = 'trash', label = 'ゴミ箱を漁る', kind = 'evidence',
            coords = vec3(-17.0, -1446.0, 30.6),
            card = { id = 'cleaner_slip', type = 'item', title = '清掃の作業票', text = '事件当日の欄に「休み」の印。ドナ・ペックは来ていない。' },
        },
    },

    -- 指紋の持ち主。鑑定するとカードが増え、侵入先が解放される
    prints = {
        p_haskin = {
            name = 'レイ・ハスキン',
            card = { id = 'print_haskin', type = 'person', title = '指紋の主：レイ・ハスキン', text = '玄関ドアの指紋は甥のものだった。住所も割れた。' },
            unlock = 'apartment',
        },
    },

    -- 不法侵入できる場所。unlockedAtStart=false なら手がかりで解放する
    breakins = {
        apartment = {
            label = 'ハスキンの家',
            -- 旧座標 (1229.2, -725.4) は satou_houserobbery #139 と同じ家だったので移した。高さは実機で要確認
            coords = vec3(1303.1, -527.4, 71.4),
            unlockedAtStart = false,
            cards = {
                { id = 'receipt', type = 'place', title = '港の貸し倉庫の領収書', text = '事件の翌日付。倉庫番号 B-14。' },
                { id = 'spare_key', type = 'item', title = 'ベローズ宅の合鍵', text = '机の引き出しに入っていた。' },
            },
        },
    },

    -- 情報屋で買える情報
    brokerInfo = {
        {
            id = 'gus_alibi', label = 'ガス・モリノの事件当夜', price = 200,
            cards = { { id = 'gus_bar', type = 'note', title = 'モリノのアリバイ', text = '事件の夜は朝までバーで飲んでいた。店主が証言。' } },
        },
        {
            id = 'haskin_address', label = 'レイ・ハスキンの住所', price = 800,
            cards = { { id = 'haskin_home', type = 'place', title = 'ハスキンの家', text = 'ミラーパークの一軒家。' } },
            unlock = 'apartment',
        },
    },
}
