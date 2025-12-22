# 建設業統合管理システム 技術スタック定義

## 1. モバイルアプリ (現場用)
* **Framework:** **Flutter** (Dart)
    * **理由:** iOS/Android両対応、パズルUIのための高い描画性能、オフライン対応の容易さ。
* **State Management:** Riverpod
* **Map Integration:** google_maps_flutter

## 2. WEBアプリ (事務・管理用)
* **Framework:** **Next.js** (App Router)
* **Language:** TypeScript
* **Styling:** Tailwind CSS
* **Hosting:** Vercel (推奨)

## 3. バックエンド & データベース
* **Platform:** **Supabase**
* **Database:** PostgreSQL (with PostGIS extension)
    * **理由:** JSON型データの扱いに優れる、位置情報検索(GIS)が標準機能、バックエンド構築工数の大幅削減。
* **Auth:** Supabase Auth
* **Storage:** Supabase Storage (写真・図面・PDF)

## 4. 外部API連携
* **Maps:** Google Maps Static API (書類への地図画像埋め込み用)