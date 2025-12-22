# 建設業統合管理システム データベース定義書

## 1. ER図（概略コンセプト）
`projects` (工事) テーブルを中心とした構成。
* **Master:** `materials`, `blackboard_templates`, `users`
* **Core:** `projects`, `customers`
* **Field Input:** `drawings`, `photos`, `daily_reports`
* **Financial:** `invoices`, `invoice_items`

---

## 2. テーブル定義詳細

### A. マスタ系 (システムの頭脳)

#### 1. `materials` (材料マスタ)
配管図作成のロジックと、請求金額の根拠となる最重要マスタ。

| カラム名 | データ型 | 論理名 | 備考 |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | 材料ID | PK |
| `category` | VARCHAR | 分類 | HIVP, VP, 鉄管, ポリ, 土工材 etc. |
| `name` | VARCHAR | 品名 | 直管, エルボ, チーズ, ソケット etc. |
| `size` | VARCHAR | 口径/サイズ | φ13, φ20, 4m, 20kg etc. |
| `unit_price` | INT | 単価 | 請求計算用 |
| `connection_type` | VARCHAR | 接続タイプ | オス, メス, フランジ, 溶接 etc. |
| **`connection_rules`** | **JSON** | **接続ルール** | `{ "connectable_to": ["HIVP-PIPE"] }` 等の定義 |
| `shape_data` | JSON | 形状データ | 作図プレビュー用の座標・SVGパスデータ |

#### 2. `blackboard_templates` (黒板テンプレート)
「お弁当」の具材と詰め合わせ定義。

| カラム名 | データ型 | 論理名 | 備考 |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | ID | PK |
| `title` | VARCHAR | テンプレート名 | 給水管布設, 舗装復旧 etc. |
| `items` | JSON | 項目定義 | 黒板表示項目リストとレイアウト |
| `sort_order` | INT | 表示順 | |

#### 3. `users` (ユーザー)

| カラム名 | データ型 | 論理名 | 備考 |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | ユーザーID | PK |
| `name` | VARCHAR | 氏名 | |
| `role` | VARCHAR | 権限 | admin, office, field |
| `unit_cost` | INT | 人工単価 | 請求時のデフォルト労務費単価 |

---

### B. 工事管理系 (コアデータ)

#### 4. `customers` (顧客)

| カラム名 | データ型 | 論理名 | 備考 |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | 顧客ID | PK |
| `name` | VARCHAR | 顧客名 | |
| `portal_access_key` | VARCHAR | ポータルキー | 顧客ログイン用 |

#### 5. `projects` (工事案件)
全ての情報の親となるテーブル。

| カラム名 | データ型 | 論理名 | 備考 |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | **工事ID** | PK |
| `customer_id` | BIGINT | 顧客ID | FK |
| `name` | VARCHAR | 工事名 | |
| `address` | VARCHAR | 現場住所 | |
| **`gps_location`** | **GEOMETRY** | **代表座標** | 地図表示・書類作成用（写真等の座標から自動更新） |
| `status` | VARCHAR | ステータス | 見積中, 着工中, 請求待, 完了 |
| `created_at` | DATETIME | 作成日 | |

---

### C. 現場インプット系 (モバイルからのデータ)

#### 6. `drawings` (図面データ)
画像ではなく構造化データとして持つ。

| カラム名 | データ型 | 論理名 | 備考 |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | 図面ID | PK |
| `project_id` | BIGINT | 工事ID | FK |
| `type` | VARCHAR | 図面種別 | plumbing(配管), earthwork(土工) |
| **`drawing_data`** | **JSON** | **図面データ** | 部材ID、座標、角度、接続関係の定義データ |
| `snapshot_url` | VARCHAR | 画像URL | プレビュー用画像 |

#### 7. `photos` (工事写真)

| カラム名 | データ型 | 論理名 | 備考 |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | 写真ID | PK |
| `project_id` | BIGINT | 工事ID | FK |
| `file_url` | VARCHAR | 画像パス | |
| `blackboard_info` | JSON | 黒板情報 | |
| **`latitude`** | **DECIMAL** | **緯度** | GPS情報 |
| **`longitude`** | **DECIMAL** | **経度** | GPS情報 |
| `taken_at` | DATETIME | 撮影日時 | |

#### 8. `daily_reports` (完了報告・日報)
請求トリガー。

| カラム名 | データ型 | 論理名 | 備考 |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | 報告ID | PK |
| `project_id` | BIGINT | 工事ID | FK |
| `reporter_id` | BIGINT | 報告者ID | FK |
| `work_date` | DATE | 作業日 | |
| `labor_hours` | DECIMAL | 人工(H) | |
| `extra_cost` | INT | 追加経費 | |
| `completion_flag` | BOOLEAN | 完了フラグ | TRUE=完全完了 |

---

### D. 金銭・書類系 (アウトプット)

#### 9. `invoices` (請求書)

| カラム名 | データ型 | 論理名 | 備考 |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | 請求書ID | PK |
| `project_id` | BIGINT | 工事ID | FK |
| `total_amount` | INT | 請求総額 | |
| `status` | VARCHAR | ステータス | 下書き, 発行済, 入金済 |
| `issue_date` | DATE | 発行日 | |

#### 10. `invoice_items` (請求明細)

| カラム名 | データ型 | 論理名 | 備考 |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | 明細ID | PK |
| `invoice_id` | BIGINT | 請求書ID | FK |
| `item_name` | VARCHAR | 項目名 | |
| `quantity` | DECIMAL | 数量 | |
| `unit_price` | INT | 単価 | |
| `amount` | INT | 金額 | |
| `source_type` | VARCHAR | 発生源 | material(図面), labor(人工), expense(経費) |