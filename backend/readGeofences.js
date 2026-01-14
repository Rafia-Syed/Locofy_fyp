const admin = require("firebase-admin");
const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function readGeofences() {
  const userId = "abc123"; // Replace with actual user ID
  try {
    const snapshot = await db.collection("geofences").where("userId", "==", userId).get();
    if (snapshot.empty) {
      console.log("No geofences found.");
      return;
    }

    snapshot.forEach(doc => {
      console.log(doc.id, "=>", doc.data());
    });
  } catch (error) {
    console.error("Error reading geofences:", error);
  }
}

readGeofences();
