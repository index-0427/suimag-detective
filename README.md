# suimag-detective（違法探偵）

FiveM / Qbox 用の副業リソースです。NPC から依頼を受け、現場の手がかり・指紋・不法侵入・情報屋を使って真相を突き止め、証拠ボードで推理を提出して報酬を得ます。

- 誰でもできる副業です。qbx_core の job / gang には登録しません。
- 名目上は違法ですが、PD プレイヤーへの通報（dispatch）は一切送りません。見つかったときの結果は「熱」が上がり、NPC 側の警戒が強まるだけです。
- 指紋は NPC だけが持ちます。プレイヤーには指紋を残しません。

設計ドキュメント：https://claude.ai/artifact/L5HrmKUUBbMcfRzgbP7KBR

## 依存

qbx_core / ox_lib / ox_inventory / ox_target / oxmysql（ox 系は暫定。実機で確認予定）

## 導入

1. このリポジトリを `resources/[suimag]/suimag-detective` などに置く（フォルダ名は `suimag-detective`）
2. `sql/install.sql` を DB に流す
3. `install/ox_inventory_items.lua` の中身を `ox_inventory/data/items.lua` に追記する
4. `server.cfg` に `ensure suimag-detective` を追加する（ox_lib・ox_target・ox_inventory より後）
5. `config.lua` の座標を実際のマップに合わせる（今の座標はすべて仮）

## 遊び方（MVP）

1. 受注ポイントの NPC に話しかけて依頼を受ける（案件は「形見の懐中時計」1本）
2. 現場（マップのマーカー）で手がかりを調べる。玄関ドアは指紋採取キットが必要
3. 情報屋で指紋カードを鑑定するか、情報を買う。犯人の住所が分かると侵入先が解放される
4. ロックピックでドアを開けて室内を物色する。失敗や目撃で熱が上がる
5. `/tantei` で証拠ボードを開き、カードを並べて線でつなぎ、推理を提出する

熱が 80 以上だと受注できず、40 以上だとロックピックのスキルチェックが難しくなります。熱は 10 分ごとに 5 下がります。

## 構成

| パス | 役割 |
| --- | --- |
| `config.lua` | 座標・アイテム名・熱・報酬 |
| `server/cases/*.lua` | 案件テンプレート（真相はサーバーだけが持つ） |
| `server/main.lua` | 案件の進行と判定 |
| `server/profile.lua` | 評判と熱の保存 |
| `client/main.lua` | NPC・ox_target・情報屋メニュー |
| `client/board.lua` / `html/` | 証拠ボード NUI |

## 未実装（MVP の後）

協力プレイ（チーム受注・ボード共有・役割分担）、尾行、盗聴・ハッキング、案件の追加。進行中の案件はサーバー再起動で消えます。
