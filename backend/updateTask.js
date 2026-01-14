const admin = require("firebase-admin");
const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function updateTask() {
  const taskId = "ZUgx0fYpU2uD01qAWay8";
  try {
    await db.collection("tasks").doc(taskId).update({ status: "done" });
    console.log("Task updated successfully!");
  } catch (error) {
    console.error("Error updating task:", error);
  }
}

updateTask();
