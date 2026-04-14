const admin = require("firebase-admin");
const fs = require("fs");

// Path to your service account JSON key
const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

// Read your JSON file
const data = JSON.parse(fs.readFileSync("quotes.json", "utf8"));

async function upload() {
  // Delete existing collection first
  const quotesRef = db.collection("quotes");
  const snapshot = await quotesRef.get();
  
  const batchDelete = db.batch();
  snapshot.forEach(doc => batchDelete.delete(doc.ref));
  await batchDelete.commit();
  console.log("Old quotes deleted!");

  // Upload new quotes
  const batch = db.batch();
  for (const key in data) {
    const docRef = db.collection("quotes").doc(key); // use key as doc ID
    batch.set(docRef, data[key]);
  }
  await batch.commit();
  console.log("New quotes uploaded!");
}

upload().catch(console.error);
