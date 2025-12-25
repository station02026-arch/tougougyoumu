# Plumbing CAD System: Basic Design, Rules & Master Data

**User Directive (2025-12-22):** This document defines the **baseline rules** for the system. Any development checks or changes that conflict with these rules must be confirmed with the user first.

## 1. 接続タイプの定義 (Connection Types)

配管の接続端部（Port）は以下の属性を持ちます。
- **Type Code**: システム内部で使用する識別子
- **Category**: 接続方式の分類（接着、ネジ、フランジ等）
- **Gender**: オス(Male) / メス(Female) の区別

| Type Code | Name (JP) | Category | Gender | Note |
| :--- | :--- | :--- | :--- | :--- |
| `male` | オス (パイプ) | Glue/Insertion | Male | パイプ外径。TS/DV継手等に挿入される側。 |
| `female` | メス (受口) | Glue/Insertion | Female | 継手の内径。パイプを受け入れる側。 |
| `pmale` | ポリオス | Poly_Thread | Male | ポリエチレン管用ネジ（オス） |
| `pfemale` | ポリメス | Poly_Thread | Female | ポリエチレン管用ネジ（メス） |
| `gmale` | 平行オス | PF/G Thread | Male | 平行ネジ（G/PF）。パッキンあたり等。 |
| `gfemale` | 平行メス | PF/G Thread | Female | 平行ネジ（G/PF）。 |
| `r` | テーパーオス | PT/R Thread | Male | テーパーネジ（R/PT）。 |
| `rc` | テーパーメス | PT/Rc Thread | Female | テーパーネジ（Rc/PT）。 |
| `tsr` | テーパーオス(VP) | VP_Thread | Male | バルブソケット等のVP変換ネジ（オス）。 |
| `tsrc` | テーパーメス(VP) | VP_Thread | Female | 水栓ソケット等のVP変換ネジ（メス）。 |
| `flange` | フランジ | Flange | Neutral | フランジ接続。 |

---

## 2. 接続互換性マトリクス (Compatibility Matrix)

**重要:** 2つのポート A と B が接続するためには、以下の条件を**すべて**満たす必要があります。

1. **口径の一致 (Size Match):** Port A のサイズ == Port B のサイズ
2. **接続ルールの適合 (Type Match):** 以下の表で `Allowed` となっている組み合わせであること。

| Port A Type | Allowed Connection (Port B Type) | 解説 |
| :--- | :--- | :--- |
| `male` | `female` | **原則:** パイプ(オス)は継手(メス)にしか接続できない。オス同士、メス同士は不可。 |
| `female` | `male` | |
| `pmale` | `pfemale` | ポリ管ネジのオス・メス接続。 |
| `pfemale` | `pmale` | |
| `gmale` | `gfemale` | 平行ネジのオス・メス接続。 |
| `gfemale` | `gmale` | |
| `r` | `rc`, `tsrc` | テーパーオスは、テーパーメス全般に接続可能。 |
| `rc` | `r`, `tsr` | |
| `tsr` | `rc`, `tsrc` | VP用テーパーオスも同様。 |
| `tsrc` | `r`, `tsr` | |
| `flange` | `flange` | フランジ同士。 |

> **禁止事項:**
> - `male` と `male` の接続は **禁止** (例: パイプとパイプは直接繋がらない)。
> - `female` と `female` の接続は **禁止** (例: ソケットとエルボは直接繋がらない。間にパイプが必要)。
> - 異なるサイズ（例: 13mm と 20mm）の直接接続は **禁止**。

---

## 3. マスタデータ構築ルール (Master Data Construction Rules)

**Web管理画面 (Web Admin) とモバイルアプリ (Mobile App) の責務分担**

### 3.1. マスタの分離 (Separation of Concerns)
*   **材料マスタ (Material Master)**:
    *   **責務**: 「単価」「請求単位」「品名」等の商業情報を管理。
    *   **役割**: アプリで部材を選択する際のリストアップ元となる。
    *   **UI制限**: Web登録画面の「形状」選択肢はあくまで**品名自動生成のための補助**であり、作図形状データそのものではない。
*   **作図マスタ (Drawing Master)**:
    *   **責務**: 「形状データ (Shape Data)」「接続ポート定義 (Connection Rules)」「描画ロジック」を管理。
    *   **連携**: 材料マスタの `drawing_master_id` カラムによって、特定の材料に形状を割り当てる。

### 3.2. カテゴリと形状の定義 (Definitions)
*   **カテゴリ (Category)**:
    *   必須: `HIVP`, `VP`, `ポリパイプ`, `鉄管`, **`バルブ`**, `その他`
    *   モバイルアプリでは、これらのカテゴリ選択時に対応する部材リストをフィルタリングする。
*   **形状タイプ (Shape Type)**:
    *   **`valve`**: Web/UI上の表示名は「**逆止付**」。一般的な「バルブ」ではなく「逆止付」として扱う。

### 3.3. マスタのサイズ解決ロジック (Size Resolution Logic)
システムは以下の優先順位で、材料（Material）に対応する作図マスタ（Drawing Master）を決定します。

1.  **完全一致 (Specific Size Match)**:
    *   `DrawingFamily` 内に、材料の `size` と完全に一致する `size` を持つ `DrawingMaster` があれば、それを使用する。
    *   用途: サイズごとに形状が物理的に異なる場合（例: 特定の大口径バルブなど）に使用。

2.  **デフォルト（汎用）一致 (Default/Generic Match)**:
    *   完全一致がない場合、`size` が `NULL` である `DrawingMaster` を使用する。
    *   **重要**: この場合、システムは「ポートサイズ」等の定義において、材料の `size` を動的に代入（Substitute）して使用する。
    *   用途: パイプ、エルボ、ソケットなど、サイズが変わっても「形状（トポロジ）」が変わらない標準部材は、基本的にこの「汎用マスタ」1つで全サイズをカバーする。

---

## 4. アプリケーション挙動ルール (App Behavior Rules)

**モバイルアプリ (Mobile App) での厳格なUIルール**

### 4.1. スマートシンク & 選択制限 (Smart Sync & Restrictions)
1.  **サイズ同期のみ (Size Only)**:
    *   接続点を選択した際、その接続点の「サイズ（口径）」に合わせてツールバーのサイズ選択のみを更新する。
    *   **禁止**: サイズ変更に伴って勝手に「部材（エルボ等）」を選択状態にすることは禁止。ユーザーの意図しない部材変更を防ぐため。
2.  **グレーアウトと無効化 (Disabled State)**:
    *   以下の**いずれか**の場合、部材ボタンはグレーアウト（半透明）され、タップ不可となる。
        1.  **マスタ未登録**: そのカテゴリ・サイズに対応する `MaterialMaster` が存在しない場合。
        2.  **接続非互換**: マスタは存在するが、現在の選択接続点と接続できない（オス・メス不一致、サイズ不一致）場合。

### 4.2. マスタデータ準拠 (Master Compliance)
*   **未登録データの不可視化**: マスタデータ（DB）に存在しないカテゴリやサイズは、アプリ上の選択肢として表示してはならない。ハードコードによる強制表示は禁止。
*   **テストデータ**: 開発用のダミーデータ生成コードを含めてはならない。

---

## 5. 特殊形状の詳細定義 (Specific Shape Definitions)

| Shape Name | 逆止付 (Valve/Reverse Check) |
| :--- | :--- |
| **Category** | `バルブ` (Valve) |
| **Code Key** | `valve` |
| **Logic** | 左側から右側への一方通行（逆止）を想定。 |
| **Port 1 (Left)** | **Parallel Male (`gmale`)** at -25.<br>平行メスネジ（`gfemale`）に接続可能。 |
| **Port 2 (Right)** | **Parallel Female (`gfemale`)** at +25.<br>平行オスネジ（`gmale`）を受け入れ可能。 |
| **Center** | バルブ記号（X印に両端縦線）。 |
| **Note** | エラス（メーター）等との接続を想定。 |

| Shape Name | 量水器 (Water Meter) |
| :--- | :--- |
| **Category** | `量水器` (Meter) |
| **Code Key** | `meter` |
| **Logic** | 両端平行オスネジ。 |
| **Port 1 (Left)** | **Parallel Male (`gmale`)** at -25. |
| **Port 2 (Right)** | **Parallel Male (`gmale`)** at +25. |
| **Note** | メーターソケット（`gfemale`）で受ける必要がある。 |
