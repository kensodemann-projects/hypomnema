import { readFileSync } from "node:fs";
import { after, before, beforeEach, describe, test } from "node:test";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  deleteDoc,
  doc,
  getDoc,
  setDoc,
  setLogLevel,
  Timestamp,
  updateDoc,
} from "firebase/firestore";

setLogLevel("silent");

const rules = readFileSync(
  join(dirname(fileURLToPath(import.meta.url)), "../../firestore.rules"),
  "utf8",
);

const entry = {
  subject: "Note",
  mood: 3,
  text: "hello",
  private: false,
  localDateTime: "2026-11-23T16:35:04",
};

const prompt = {
  text: "What's something you're looking forward to?",
};

async function seedPrompt() {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), "prompts/prompt-001"), prompt);
  });
}

let testEnv;

describe("journal entry rules", { concurrency: 1 }, () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId: "kws-hypomnema",
      firestore: { rules },
    });
  });

  after(async () => {
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
  });

  test("Alice can create, read, and update her own journal entry", async () => {
    const alice = testEnv.authenticatedContext("alice").firestore();
    const reference = doc(alice, "users/alice/journalEntries/entry-1");

    await assertSucceeds(setDoc(reference, entry));
    await assertSucceeds(getDoc(reference));
    await assertSucceeds(updateDoc(reference, { text: "updated" }));
  });

  test("Alice cannot read or write Bob's journal entry", async () => {
    const alice = testEnv.authenticatedContext("alice").firestore();
    const reference = doc(alice, "users/bob/journalEntries/entry-1");

    await assertFails(getDoc(reference));
    await assertFails(setDoc(reference, entry));
  });

  test("Bob cannot read or write Alice's journal entry", async () => {
    const alice = testEnv.authenticatedContext("alice").firestore();
    await assertSucceeds(
      setDoc(doc(alice, "users/alice/journalEntries/entry-1"), entry),
    );

    const bob = testEnv.authenticatedContext("bob").firestore();
    const reference = doc(bob, "users/alice/journalEntries/entry-1");

    await assertFails(getDoc(reference));
    await assertFails(setDoc(reference, entry));
    await assertFails(updateDoc(reference, { text: "nope" }));
  });

  test("a signed-out person cannot read or write a journal entry", async () => {
    const signedOut = testEnv.unauthenticatedContext().firestore();
    const reference = doc(signedOut, "users/alice/journalEntries/entry-1");

    await assertFails(getDoc(reference));
    await assertFails(setDoc(reference, entry));
  });

  test("a signed-in person can read a prompt and cannot write one", async () => {
    await seedPrompt();
    const alice = testEnv.authenticatedContext("alice").firestore();
    const reference = doc(alice, "prompts/prompt-001");

    await assertSucceeds(getDoc(reference));
    await assertFails(setDoc(reference, prompt));
    await assertFails(updateDoc(reference, { text: "changed" }));
    await assertFails(deleteDoc(reference));
  });

  test("a signed-out person cannot read or write a prompt", async () => {
    await seedPrompt();
    const signedOut = testEnv.unauthenticatedContext().firestore();
    const reference = doc(signedOut, "prompts/prompt-001");

    await assertFails(getDoc(reference));
    await assertFails(setDoc(reference, prompt));
    await assertFails(updateDoc(reference, { text: "changed" }));
    await assertFails(deleteDoc(reference));
  });
});

const journalingGoal = {
  count: 1,
  period: "day",
  startDate: "2026-12-07",
};

describe("journaling goal rules", { concurrency: 1 }, () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId: "kws-hypomnema",
      firestore: { rules },
    });
  });

  after(async () => {
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
  });

  test("Alice can create, read, and update her journaling goal", async () => {
    const alice = testEnv.authenticatedContext("alice").firestore();
    const reference = doc(alice, "users/alice/goals/journaling");

    await assertSucceeds(setDoc(reference, journalingGoal));
    await assertSucceeds(getDoc(reference));
    await assertSucceeds(updateDoc(reference, { count: 2 }));
  });

  test("Bob cannot read or write Alice's journaling goal", async () => {
    const alice = testEnv.authenticatedContext("alice").firestore();
    await assertSucceeds(
      setDoc(doc(alice, "users/alice/goals/journaling"), journalingGoal),
    );

    const bob = testEnv.authenticatedContext("bob").firestore();
    const reference = doc(bob, "users/alice/goals/journaling");

    await assertFails(getDoc(reference));
    await assertFails(setDoc(reference, journalingGoal));
    await assertFails(updateDoc(reference, { count: 2 }));
  });

  test("a signed-out person cannot read or write a journaling goal", async () => {
    const signedOut = testEnv.unauthenticatedContext().firestore();
    const reference = doc(signedOut, "users/alice/goals/journaling");

    await assertFails(getDoc(reference));
    await assertFails(setDoc(reference, journalingGoal));
  });
});

const frequencyGoal = {
  name: "Exercise",
  type: "frequency",
  count: 4,
  period: "week",
  startDate: "2026-12-07",
  createdAt: Timestamp.fromDate(new Date("2026-12-07T12:00:00Z")),
};

describe("frequency goal rules", { concurrency: 1 }, () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId: "kws-hypomnema",
      firestore: { rules },
    });
  });

  after(async () => {
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
  });

  test("Alice can create, read, update, and delete her frequency goal", async () => {
    const alice = testEnv.authenticatedContext("alice").firestore();
    const reference = doc(alice, "users/alice/goals/goal-1");

    await assertSucceeds(setDoc(reference, frequencyGoal));
    await assertSucceeds(getDoc(reference));
    await assertSucceeds(updateDoc(reference, { count: 5 }));
    await assertSucceeds(deleteDoc(reference));
  });

  test("Bob cannot read or write Alice's frequency goal", async () => {
    const alice = testEnv.authenticatedContext("alice").firestore();
    await assertSucceeds(
      setDoc(doc(alice, "users/alice/goals/goal-1"), frequencyGoal),
    );

    const bob = testEnv.authenticatedContext("bob").firestore();
    const reference = doc(bob, "users/alice/goals/goal-1");

    await assertFails(getDoc(reference));
    await assertFails(setDoc(reference, frequencyGoal));
    await assertFails(updateDoc(reference, { count: 5 }));
    await assertFails(deleteDoc(reference));
  });

  test("a signed-out person cannot read or write a frequency goal", async () => {
    const signedOut = testEnv.unauthenticatedContext().firestore();
    const reference = doc(signedOut, "users/alice/goals/goal-1");

    await assertFails(getDoc(reference));
    await assertFails(setDoc(reference, frequencyGoal));
  });
});

const trackingEntry = {
  localDateTime: "2026-12-07T21:15:00",
  createdAt: Timestamp.fromDate(new Date("2026-12-08T15:00:00Z")),
};

describe("tracking entry rules", { concurrency: 1 }, () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId: "kws-hypomnema",
      firestore: { rules },
    });
  });

  after(async () => {
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
  });

  test("Alice can create, read, update, and delete her tracking entry", async () => {
    const alice = testEnv.authenticatedContext("alice").firestore();
    const reference = doc(alice, "users/alice/goals/goal-1/entries/entry-1");

    await assertSucceeds(setDoc(reference, trackingEntry));
    await assertSucceeds(getDoc(reference));
    await assertSucceeds(
      updateDoc(reference, { memo: "felt good", localDateTime: "2026-12-06T18:30:00" }),
    );
    await assertSucceeds(deleteDoc(reference));
  });

  test("Bob cannot read or write Alice's tracking entry", async () => {
    const alice = testEnv.authenticatedContext("alice").firestore();
    await assertSucceeds(
      setDoc(doc(alice, "users/alice/goals/goal-1/entries/entry-1"), trackingEntry),
    );

    const bob = testEnv.authenticatedContext("bob").firestore();
    const reference = doc(bob, "users/alice/goals/goal-1/entries/entry-1");

    await assertFails(getDoc(reference));
    await assertFails(setDoc(reference, trackingEntry));
    await assertFails(
      updateDoc(reference, { memo: "felt good", localDateTime: "2026-12-06T18:30:00" }),
    );
    await assertFails(deleteDoc(reference));
  });

  test("a signed-out person cannot read or write a tracking entry", async () => {
    const signedOut = testEnv.unauthenticatedContext().firestore();
    const reference = doc(signedOut, "users/alice/goals/goal-1/entries/entry-1");

    await assertFails(getDoc(reference));
    await assertFails(setDoc(reference, trackingEntry));
  });
});
