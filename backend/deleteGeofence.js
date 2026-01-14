const admin = require("firebase-admin");
const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function deleteGeofence() {
  const geofenceId = "vQMoVbIZOUKFRbw5LuGt"; 
  try {
    await db.collection("geofences").doc(geofenceId).delete();
    console.log("Geofence deleted successfully!");
  } catch (error) {
    console.error("Error deleting geofence:", error);
  }
}

deleteGeofence();
