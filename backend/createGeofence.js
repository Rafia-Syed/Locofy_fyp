const admin = require("firebase-admin");
const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function createGeofence() {
  const geofence = {
    userId: "abc123",
    label: "Home",
    lat: 24.8607,
    lng: 67.0011,
    radius: 300,
    createdAt: new Date()
  };

  try {
    await db.collection("geofences").add(geofence);
    console.log("Geofence created successfully!");
  } catch (error) {
    console.error("Error adding geofence:", error);
  }
}

createGeofence();
