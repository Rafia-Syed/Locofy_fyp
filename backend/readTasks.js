const admin = require("firebase-admin");
const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function readTasks() {
  const userId = "abc123"; // Replace with dynamic ID if you want
  try {
    const snapshot = await db.collection("tasks").where("userId", "==", userId).get();
    if (snapshot.empty) {
      console.log("No tasks found.");
      return;
    }

    snapshot.forEach(doc => {
      console.log(doc.id, "=>", doc.data());
    });
  } catch (error) {
    console.error("Error reading tasks:", error);
  }
}

readTasks();
