# ブックセレンディピティ (Book Serendipity)
### 〜 本との偶然の出会い 〜

読書記録とユーザー同士の完全匿名での感想交換を組み合わせた Flutter モバイルアプリケーションです。

---

## 🌟 主な機能

1. **読書記録（本棚）**
   - 「読んでいる」「読了」「読みたい」のステータス管理
   - ISBNバーコードスキャン（`mobile_scanner` / EAN-13）
   - 書籍名・キーワード検索（openBD & Google Books API 自動フォールバック）
   - 手動での書籍登録
   - 自分だけの非公開感想メモ

2. **毎日1回、誰かの感想が届く機能**
   - 毎日朝4時（JST）にリセット
   - 感想を書いたユーザー情報は完全非公開
   - 届いた感想から「読みたい本」へワンタップ登録
   - お気に入り保存（保存上限なし）

3. **感想投稿・感想交換機能**
   - 20〜2000文字の感想を投稿すると、別のユーザーの感想を1通受け取る
   - 1日最大5通まで交換可能（投稿自体は無制限）
   - 完全匿名・同一感想の重複再配信防止

4. **届いた感想の手紙箱**
   - 過去に届いた感想を50件まで保存・見返し可能

---

## 🛠 技術スタック

- **フロントエンド:** Flutter 3.38+ / Dart 3.10+
- **状態管理:** Riverpod 3.x (AsyncNotifier / Notifier)
- **ルーティング:** go_router (StatefulShellRoute / ボトムナビゲーション)
- **書籍API:** openBD API（一次検索） + Google Books API（書影補完・キーワード検索）
- **バーコードスキャン:** mobile_scanner (ISBN 978/979フィルタリング)
- **バックエンド:** Firebase Authentication（匿名認証）, Cloud Firestore, Cloud Functions (TypeScript)

---

## 🚀 起動方法

### 1. 依存パッケージの取得
```bash
flutter pub get
```

### 2. アプリの起動（ローカルモック＆デモデータ内蔵）
Firebaseがまだ接続されていないローカル開発環境でも、安全にモックリポジトリが動作して全画面の体験が可能です。
```bash
flutter run
```

### 3. 静的解析とテストの実行
```bash
flutter analyze
flutter test
```

---

## ☁️ Firebase 本番環境セットアップ

1. [Firebase Console](https://console.firebase.google.com/) でプロジェクトを作成
2. Authentication で **「匿名認証」** を有効化
3. Firestore Database を作成
4. ルールのデプロイ:
   ```bash
   firebase deploy --only firestore:rules
   ```
5. Cloud Functions のデプロイ:
   ```bash
   cd functions
   npm install
   npm run build
   firebase deploy --only functions
   ```
