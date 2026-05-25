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
            getFirstName(userData.fullName) ||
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

// ========================================
// BIRTHDAY AUTOMATION PUSH
// ========================================

exports.sendBirthdayAutomationNotifications = functions.pubsub
    .schedule("every 60 minutes")
    .timeZone("Europe/Berlin")
    .onRun(async () => {
      try {
        const now = new Date();

        const berlinDate = new Intl.DateTimeFormat("de-DE", {
          timeZone: "Europe/Berlin",
          year: "numeric",
          month: "2-digit",
          day: "2-digit",
          hour: "2-digit",
          hour12: false,
        }).formatToParts(now);

        const day = Number(
            berlinDate.find((part) => part.type === "day").value,
        );

        const month = Number(
            berlinDate.find((part) => part.type === "month").value,
        );

        const hour = Number(
            berlinDate.find((part) => part.type === "hour").value,
        );

        const year = Number(
            berlinDate.find((part) => part.type === "year").value,
        );

        if (hour < 6 || hour > 22) {
          console.log("🌙 Außerhalb erlaubter Zeit. Kein Versand.");
          return null;
        }

        const dateKey =
          `${year}-${String(month).padStart(2, "0")}-` +
          `${String(day).padStart(2, "0")}`;

        const settingsSnapshot = await db
            .collectionGroup("automationSettings")
            .where("birthdayAutomationEnabled", "==", true)
            .get();

        if (settingsSnapshot.empty) {
          console.log("⚠️ Keine aktiven Geburtstags-Automationen");
          return null;
        }

        for (const settingsDoc of settingsSnapshot.docs) {
          const settingsData = settingsDoc.data() || {};
          const businessRef = settingsDoc.ref.parent.parent;

          if (!businessRef) {
            continue;
          }

          const businessId = businessRef.id;
          const businessDoc = await businessRef.get();

          if (!businessDoc.exists) {
            continue;
          }

          const businessData = businessDoc.data() || {};

          const businessName =
            businessData.name ||
            businessData.businessName ||
            "Geschäft";

          const birthdayMessage =
            settingsData.birthdayMessage ||
            "Hallo {name}, alles Gute zum Geburtstag! 🎉";

          const birthdayGift =
            settingsData.birthdayGift ||
            "";

          const followersSnapshot = await businessRef
              .collection("followers")
              .get();

          if (followersSnapshot.empty) {
            continue;
          }

          for (const followerDoc of followersSnapshot.docs) {
            const followerData = followerDoc.data() || {};
            const userId = followerData.userId || followerDoc.id;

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
              continue;
            }

            const userBirthMonth = Number(userData.birthMonth);
            const userBirthDay = Number(userData.birthDay);

            if (userBirthMonth !== month || userBirthDay !== day) {
              continue;
            }

            const preferredHour =
              Number(userData.preferredNotificationHour || 15);

            if (preferredHour !== hour) {
              continue;
            }

            const tokens = userData.fcmTokens || [];

            if (tokens.length === 0) {
              continue;
            }

            const logId = `${dateKey}_${userId}`;
            const logRef = businessRef
                .collection("birthdayAutomationLogs")
                .doc(logId);

            const logDoc = await logRef.get();

            if (logDoc.exists) {
              console.log(
                  `⏭️ Geburtstags-Push schon gesendet: ${logId}`,
              );
              continue;
            }

            const firstName =
              getFirstName(userData.fullName) ||
              userData.firstName ||
              userData.name ||
              "Kunde";

            let finalMessage = birthdayMessage.replace(
                "{name}",
                firstName,
            );

            if (birthdayGift.trim().length > 0) {
              finalMessage =
                `${finalMessage}\n\nDein Geschenk: ${birthdayGift}`;
            }

            await db
                .collection("users")
                .doc(userId)
                .collection("notifications")
                .add({
                  type: "birthday",
                  kind: "birthday",
                  businessId: businessId,
                  businessName: businessName,
                  title: "Alles Gute zum Geburtstag 🎉",
                  message: finalMessage,
                  gift: birthdayGift,
                  isRead: false,
                  createdAt:
                    admin.firestore.FieldValue.serverTimestamp(),
                });

            const uniqueTokens = [...new Set(tokens)];

            const pushMessage = {
              notification: {
                title: "Alles Gute zum Geburtstag 🎉",
                body: `${businessName}: ${birthdayGift || finalMessage}`,
              },

              data: {
                type: "birthday",
                businessId: businessId,
              },

              tokens: uniqueTokens,
            };

            const response = await admin
                .messaging()
                .sendEachForMulticast(pushMessage);

            await logRef.set({
              userId: userId,
              businessId: businessId,
              businessName: businessName,
              dateKey: dateKey,
              hour: hour,
              successCount: response.successCount,
              failureCount: response.failureCount,
              createdAt:
                admin.firestore.FieldValue.serverTimestamp(),
            });

            console.log(
                `🎂 Birthday Push gesendet an ${firstName}: ` +
                `${response.successCount}`,
            );
          }
        }

        return null;
      } catch (error) {
        console.error(
            "❌ Fehler sendBirthdayAutomationNotifications:",
            error,
        );

        return null;
      }
    });

// ========================================
// SEND INDIVIDUAL PUSH MESSAGE
// ========================================

exports.sendCustomFollowerPush = functions.firestore
    .document("users/{userId}/notifications/{notificationId}")
    .onCreate(async (snap, context) => {
      try {
        const data = snap.data();

        if (!data) {
          return null;
        }

        if (data.type !== "customBusinessPush") {
          return null;
        }

        const userId = context.params.userId;

        const userDoc = await db
            .collection("users")
            .doc(userId)
            .get();

        if (!userDoc.exists) {
          console.log("❌ User nicht gefunden");
          return null;
        }

        const userData = userDoc.data() || {};

        if (userData.pushNotifications === false) {
          console.log("🔕 Push deaktiviert");
          return null;
        }

        const tokens = userData.fcmTokens || [];

        if (tokens.length === 0) {
          console.log("❌ Keine Tokens");
          return null;
        }

        const uniqueTokens = [...new Set(tokens)];

        const message = {
          notification: {
            title: data.title || "Neue Nachricht",
            body: data.message || "",
          },

          data: {
            type: "customBusinessPush",
          },

          tokens: uniqueTokens,
        };

        const response = await admin
            .messaging()
            .sendEachForMulticast(message);

        console.log(
            `✅ Individuelle Push gesendet: ${response.successCount}`,
        );

        console.log(
            `❌ Fehlgeschlagen: ${response.failureCount}`,
        );

        return null;
      } catch (error) {
        console.error(
            "❌ Fehler sendCustomFollowerPush:",
            error,
        );

        return null;
      }
    });

// ========================================
// HELPERS
// ========================================

/**
 * Gibt den Vornamen aus einem vollständigen Namen zurück.
 *
 * @param {string} fullName Vollständiger Name.
 * @return {string} Vorname oder leerer String.
 */
function getFirstName(fullName) {
  if (!fullName || typeof fullName !== "string") {
    return "";
  }

  return fullName
      .trim()
      .split(" ")[0];
}
