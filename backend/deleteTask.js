const admin = require("firebase-admin");
const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function deleteTask() {
  const taskId = "ZUgx0fYpU2uD01qAWay8";
  try {
    await db.collection("tasks").doc(taskId).delete();
    console.log("Task deleted successfully!");
  } catch (error) {
    console.error("Error deleting task:", error);
  }
}

deleteTask();
