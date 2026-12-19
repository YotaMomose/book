import * as admin from "firebase-admin";
import * as functions from "firebase-functions";

admin.initializeApp();
const db = admin.firestore();

const MAX_DAILY_EXCHANGES = 5;
const MAX_DAILY_AD_REWARDS = 5;

/**
 * 日本時間（JST = UTC+9）午前4時を基準とするアプリ日付文字列（"YYYY-MM-DD"）を取得
 */
function getEffectiveJstDateString(date = new Date()): string {
  const utc = date.getTime() + date.getTimezoneOffset() * 60000;
  const jst = new Date(utc + 9 * 3600000);

  // 午前4時より前は前日扱い
  if (jst.getHours() < 4) {
    jst.setDate(jst.getDate() - 1);
  }

  const y = jst.getFullYear();
  const m = String(jst.getMonth() + 1).padStart(2, "0");
  const d = String(jst.getDate()).padStart(2, "0");
  return `${y}-${m}-${d}`;
}

/**
 * 他者の有効な感想から1件抽選し、delivery ドキュメントを作成する共通ヘルパー
 */
async function pickAndCreateDelivery(
  transaction: FirebaseFirestore.Transaction,
  uid: string,
  deliveryType: "daily" | "exchange" | "ad_reward"
): Promise<Record<string, unknown> | null> {
  // 既に受け取った感想のID一覧を取得（過去50件）
  const deliveriesSnapshot = await db
    .collection(`users/${uid}/deliveries`)
    .orderBy("deliveredAt", "desc")
    .limit(50)
    .get();

  const deliveredReviewIds = new Set(
    deliveriesSnapshot.docs.map((doc) => doc.data().reviewId)
  );

  // 感想プールから候補を取得（自分のものを除外）
  const reviewsSnapshot = await db
    .collection("reviews")
    .where("isActive", "==", true)
    .limit(50)
    .get();

  const eligibleReviews = reviewsSnapshot.docs.filter((doc) => {
    const rData = doc.data();
    return rData.uid !== uid && !deliveredReviewIds.has(doc.id);
  });

  if (eligibleReviews.length === 0) {
    return null;
  }

  // ランダムに1件選択
  const randomIndex = Math.floor(Math.random() * eligibleReviews.length);
  const chosenReview = eligibleReviews[randomIndex];
  const rData = chosenReview.data();

  // delivery ドキュメントを作成（投稿者UIDは完全秘匿）
  const deliveryRef = db.collection(`users/${uid}/deliveries`).doc();
  const deliveryData: Record<string, unknown> = {
    id: deliveryRef.id,
    reviewId: chosenReview.id,
    type: deliveryType,
    isFavorite: false,
    deliveredAt: admin.firestore.FieldValue.serverTimestamp(),
    reviewText: rData.text,
    isSpoiler: rData.isSpoiler ?? false,
    bookId: rData.bookId,
    bookTitle: rData.bookTitle,
    bookAuthor: rData.bookAuthor,
    bookThumbnailUrl: rData.bookThumbnailUrl || null,
    bookIsbn: rData.bookIsbn || null,
  };

  transaction.set(deliveryRef, deliveryData);
  return deliveryData;
}

/**
 * 毎日1回の感想配信処理
 */
export const getDailyReview = functions.https.onCall(async (data, context) => {
  const uid = context.auth?.uid;
  if (!uid) {
    throw new functions.https.HttpsError("unauthenticated", "認証が必要です。");
  }

  const todayStr = getEffectiveJstDateString();
  const userRef = db.collection("users").doc(uid);

  return await db.runTransaction(async (transaction) => {
    const userDoc = await transaction.get(userRef);
    const userData = userDoc.exists ? userDoc.data() : null;

    const lastDeliveryDate = userData?.lastDeliveryDate || "";
    if (lastDeliveryDate === todayStr) {
      throw new functions.https.HttpsError(
        "already-exists",
        "本日の感想は既に受け取っています。"
      );
    }

    const deliveryData = await pickAndCreateDelivery(transaction, uid, "daily");
    if (!deliveryData) {
      return { delivery: null, message: "現在届けられる感想がありません。" };
    }

    // ユーザーの日次カウンターを更新
    transaction.set(
      userRef,
      {
        lastDeliveryDate: todayStr,
        dailyDeliveryCount: 1,
        lastActiveAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    return { delivery: deliveryData };
  });
});

/**
 * 感想投稿・感想交換処理
 */
export const exchangeReview = functions.https.onCall(async (data, context) => {
  const uid = context.auth?.uid;
  if (!uid) {
    throw new functions.https.HttpsError("unauthenticated", "認証が必要です。");
  }

  const { text, bookId, bookTitle, bookAuthor, bookThumbnailUrl, bookIsbn, isSpoiler } = data;

  // バリデーション（20〜2000文字）
  const trimmed = (text || "").trim();
  if (trimmed.length < 20 || trimmed.length > 2000) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "感想は20文字以上2000文字以内で入力してください。"
    );
  }

  const todayStr = getEffectiveJstDateString();
  const userRef = db.collection("users").doc(uid);

  return await db.runTransaction(async (transaction) => {
    const userDoc = await transaction.get(userRef);
    const userData = userDoc.exists ? userDoc.data() : null;

    let exchangeCountToday = userData?.exchangeCountToday || 0;
    const lastExchangeDate = userData?.lastExchangeDate || "";

    // 日付が変わっていればカウンターリセット
    if (lastExchangeDate !== todayStr) {
      exchangeCountToday = 0;
    }

    if (exchangeCountToday >= MAX_DAILY_EXCHANGES) {
      throw new functions.https.HttpsError(
        "resource-exhausted",
        "本日の感想交換上限（5件）に達しました。"
      );
    }

    // 抽選読み込みを先に実行（トランザクションの読み込み先行ルールに準拠）
    const deliveryData = await pickAndCreateDelivery(transaction, uid, "exchange");

    // 1. 新しい感想を reviews コレクションに保存
    const reviewRef = db.collection("reviews").doc();
    transaction.set(reviewRef, {
      id: reviewRef.id,
      uid: uid,
      bookId: bookId,
      text: trimmed,
      bookTitle: bookTitle,
      bookAuthor: bookAuthor,
      bookThumbnailUrl: bookThumbnailUrl || null,
      bookIsbn: bookIsbn || null,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      isActive: true,
      isSpoiler: Boolean(isSpoiler),
    });

    // 2. カウンターを更新
    transaction.set(
      userRef,
      {
        exchangeCountToday: exchangeCountToday + 1,
        lastExchangeDate: todayStr,
        lastActiveAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    if (!deliveryData) {
      return {
        delivery: null,
        message: "投稿ありがとうございます！現在届けられる他のユーザーの感想がありません。",
      };
    }

    return { delivery: deliveryData };
  });
});

/**
 * 広告視聴による感想受け取り処理（1日5回まで・朝4時リセット）
 */
export const claimAdRewardReview = functions.https.onCall(async (data, context) => {
  const uid = context.auth?.uid;
  if (!uid) {
    throw new functions.https.HttpsError("unauthenticated", "認証が必要です。");
  }

  const todayStr = getEffectiveJstDateString();
  const userRef = db.collection("users").doc(uid);

  return await db.runTransaction(async (transaction) => {
    const userDoc = await transaction.get(userRef);
    const userData = userDoc.exists ? userDoc.data() : null;

    let adRewardCountToday = userData?.adRewardCountToday || 0;
    const lastAdRewardDate = userData?.lastAdRewardDate || "";

    // 日付が変わっていればカウンターリセット
    if (lastAdRewardDate !== todayStr) {
      adRewardCountToday = 0;
    }

    if (adRewardCountToday >= MAX_DAILY_AD_REWARDS) {
      throw new functions.https.HttpsError(
        "resource-exhausted",
        "本日の広告視聴での感想受け取り上限（5件）に達しました。"
      );
    }

    const deliveryData = await pickAndCreateDelivery(transaction, uid, "ad_reward");
    if (!deliveryData) {
      return {
        delivery: null,
        message: "現在届けられる他のユーザーの感想がありません。",
      };
    }

    // 受け取りに成功した場合のみカウンターを更新
    transaction.set(
      userRef,
      {
        adRewardCountToday: adRewardCountToday + 1,
        lastAdRewardDate: todayStr,
        lastActiveAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    return { delivery: deliveryData };
  });
});
