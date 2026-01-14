const admin = require("firebase-admin");

// Path to your service account key file
const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function createTask() {
  const task = {
    userId: "abc123",
    title: "Buy groceries",
    location: {
      lat: 24.8607,
      lng: 67.0011,
      radius: 300,
      label: "Home"
    },
    status: "pending",
    timestamp: new Date()
  };

  try {
    await db.collection("tasks").add(task);
    console.log("Task created successfully!");
  } catch (error) {
    console.error("Error adding task:", error);
  }
}

createTask();
