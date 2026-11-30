import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { applicationDefault, initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";

const production = process.argv.includes("--production");
const verify = process.argv.includes("--verify");
const host = process.env.FIRESTORE_EMULATOR_HOST;

if (production && host) {
  console.error(
    "Unset FIRESTORE_EMULATOR_HOST before loading or verifying production.",
  );
  process.exit(1);
}
if (!production && !host) {
  console.error("Set FIRESTORE_EMULATOR_HOST, for example 127.0.0.1:8080.");
  process.exit(1);
}

const promptsPath = join(
  dirname(fileURLToPath(import.meta.url)),
  "../prompts/starting-prompts.json",
);
const prompts = JSON.parse(readFileSync(promptsPath, "utf8"));

if (production) {
  initializeApp({
    credential: applicationDefault(),
    projectId: "kws-hypomnema",
  });
} else {
  initializeApp({ projectId: "kws-hypomnema" });
}

const firestore = getFirestore();

if (verify) {
  let failed = false;
  for (const prompt of prompts) {
    const snapshot = await firestore.collection("prompts").doc(prompt.id).get();
    if (!snapshot.exists || snapshot.get("text") !== prompt.text) {
      console.error(`prompts/${prompt.id} is missing or has different text.`);
      failed = true;
    }
  }
  if (failed) {
    process.exit(1);
  }
  console.log(`Verified ${prompts.length} prompts.`);
} else {
  const batch = firestore.batch();
  for (const prompt of prompts) {
    batch.set(firestore.collection("prompts").doc(prompt.id), {
      text: prompt.text,
    });
  }
  await batch.commit();
  console.log(`Wrote ${prompts.length} prompts.`);
}
