const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");

admin.initializeApp();

const db = admin.firestore();

// ========================================
// NEW OFFER PUSH NOTIFICATION
// ========================================

exports.sendNewOfferNotification = functions.firestore
    .document("offers/{offerId}")
    .onCreate(async (snap, context) => {
      try {
        const offer = snap.data();

        if (!offer) {
          console.log("❌ Kein Angebot gefunden");
          return null;
        }

        const businessId = offer.businessId;

        if (!businessId) {
          console.log("❌ Keine businessId");
          return null;
        }

        const businessDoc = await db
            .collection("businesses")
            .doc(businessId)
            .get();

        if (!businessDoc.exists) {
          console.log("❌ Geschäft nicht gefunden");
          return null;
        }

        const businessData = businessDoc.data() || {};

        const businessName =
          businessData.name ||
          businessData.businessName ||
          "Geschäft";

        const followersSnapshot = await db
            .collection("businesses")
            .doc(businessId)
            .collection("followers")
            .get();

        if (followersSnapshot.empty) {
          console.log("⚠️ Keine Follower");
          return null;
        }

        const notifications = [];
        const allTokens = [];

        for (const followerDoc of followersSnapshot.docs) {
          const followerData = followerDoc.data();
          const userId = followerData.userId;

          if (!userId) {
            continue;
          }

          const userDoc = await db
              .collection("users")
              .doc(userId)
              .get();

          if (!userDoc.exists) {
            continue;
          }

          const userData = userDoc.data() || {};

          if (userData.pushNotifications === false) {
            console.log(`🔕 Push deaktiviert für User: ${userId}`);
            continue;
          }

          const firstName =
            userData.firstName ||
            userData.name ||
            "Kunde";

          const tokens = userData.fcmTokens || [];

          if (tokens.length > 0) {
            allTokens.push(...tokens);
          }

          notifications.push(
              db
                  .collection("users")
                  .doc(userId)
                  .collection("notifications")
                  .add({
                    type: "offer",
                    kind: "offer",
                    businessId: businessId,
                    offerId: context.params.offerId,

                    title: "Neues Angebot",

                    message:
                      `${businessName} hat ein neues Angebot erstellt: ` +
                      `${offer.title || "Neues Angebot"}`,

                    personalizedMessage:
                      `Hallo ${firstName}, ` +
                      `${businessName} hat ein neues Angebot für dich.`,

                    businessName: businessName,
                    offerTitle: offer.title || "",

                    isRead: false,

                    createdAt:
                      admin.firestore.FieldValue.serverTimestamp(),
                  }),
          );
        }

        await Promise.all(notifications);

        if (allTokens.length > 0) {
          const uniqueTokens = [...new Set(allTokens)];

          const message = {
            notification: {
              title: "Neues Angebot",
              body:
                `${businessName}: ` +
                `${offer.title || "Neues Angebot"}`,
            },

            data: {
              type: "offer",
              businessId: businessId,
              offerId: context.params.offerId,
            },

            tokens: uniqueTokens,
          };

          const response = await admin
              .messaging()
              .sendEachForMulticast(message);

          console.log(
              `✅ Push gesendet: ${response.successCount}`,
          );

          console.log(
              `❌ Fehlgeschlagen: ${response.failureCount}`,
          );
        } else {
          console.log("⚠️ Keine aktiven Push Tokens gefunden");
        }

        return null;
      } catch (error) {
        console.error(
            "❌ Fehler sendNewOfferNotification:",
            error,
        );

        return null;
      }
    });

