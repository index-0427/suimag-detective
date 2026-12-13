# suimag-detective（違法探偵）

FiveM / Qbox 用の副業リソースです。NPC から依頼を受け、現場の手がかり・指紋・不法侵入・情報屋を使って真相を突き止め、証拠ボードで推理を提出して報酬を得ます。

- 誰でもできる副業です。qbx_core の job / gang には登録しません。
- 名目上は違法ですが、PD プレイヤーへの通報（dispatch）は一切送りません。見つかったときの結果は「熱」が上がり、NPC 側の警戒が強まるだけです。
- 指紋は NPC だけが持ちます。プレイヤーには指紋を残しません。

設計ドキュメント：https://claude.ai/artifact/L5HrmKUUBbMcfRzgbP7KBR

## 依存

qbx_core / ox_lib / ox_inventory / ox_target / oxmysql（test02 で確認済み：qbx_core 1.23.0、ox_lib 3.32.3、ox_target 1.17.3、oxmysql 2.12.3、ox_inventory 2.45.0 グリッド版フォーク）

## 導入

1. このリポジトリを `resources/[standalone]/suimag-detective` に置く（フォルダ名は `suimag-detective`）。test02 では suimag 系はここに置いている。`[standalone]` は server.cfg で `[ox]`・`[qbx]` の後に `ensure` されるので、server.cfg への追記は不要。置いた時点で次の再起動から自動で起動する点に注意
2. `sql/install.sql` を DB に流す
3. `install/ox_inventory_items.lua` の中身を `ox_inventory/data/items.lua` に追記する（test02 の ox_inventory はグリッド版。`width`/`height` を省くと 1×1）
4. `config.lua` と `server/cases/*.lua` の座標を実機で確かめる。test02 の既存リソースと重ならない場所に置き直してあるが、高さ（z）と向きは未確認

## 遊び方（MVP）

1. 受注ポイントの NPC に話しかけて依頼を受ける（案件は「形見の懐中時計」1本）
2. 情報屋で調査キットを買う（$1,500。1つあれば使い回せる）
3. 現場（マップのマーカー）で手がかりを調べる。指紋の採取と証拠品の回収には調査キットが必要
4. 情報屋で採った指紋を鑑定してもらうか、情報を買う。犯人の住所が分かると侵入先が解放される
5. 調査キットでドアをこじ開けて室内を物色する。失敗や目撃で熱が上がる
6. `/tantei` か調査キットを使って証拠ボードを開き、カードを並べて線でつなぎ、推理を提出する

熱が 80 以上だと受注できず、40 以上だと解錠のスキルチェックが難しくなります。熱は 10 分ごとに 5 下がります。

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
