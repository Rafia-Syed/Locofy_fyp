const admin = require("firebase-admin");
const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function updateGeofence() {
  const geofenceId = "vQMoVbIZOUKFRbw5LuGt"; 
  try {
    await db.collection("geofences").doc(geofenceId).update({
      radius: 500 // new radius value
    });
    console.log("Geofence updated successfully!");
  } catch (error) {
    console.error("Error updating geofence:", error);
  }
}

updateGeofence();
