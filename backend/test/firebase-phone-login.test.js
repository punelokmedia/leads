import assert from "node:assert/strict";
import test from "node:test";
import { initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";

process.env.FIREBASE_PHONE_PROJECT_ID = "test-nextlead";
process.env.JWT_SECRET = "test-nextlead-session-secret";
process.env.RESEND_API_KEY = "re_test_only";
process.env.RAZORPAY_KEY_ID = "test_key";
process.env.RAZORPAY_KEY_SECRET = "test_secret";

const { loginWithFirebasePhone, verifyFirebaseSessionPhone } =
  await import("../src/Controllers/auth.controller.js");
const { User } = await import("../src/Models/user.model.js");
const auth = getAuth(initializeApp({ projectId: "test-nextlead" }, "nextlead-phone-login"));
const phoneNumber = "9876543210";
const claims = {
  phone_number: `+91${phoneNumber}`,
  auth_time: Math.floor(Date.now() / 1000),
  firebase: { sign_in_provider: "phone" },
};

async function invoke(handler, user) {
  const req = { body: { idToken: "firebase-token", phoneNumber: "9000000000" }, user };
  const res = {
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(body) {
      this.body = body;
      return this;
    },
  };
  return handler(req, res);
}

test("Firebase phone login uses the signed phone number and issues a NextLead session", async (t) => {
  t.mock.method(auth, "verifyIdToken", async () => claims);
  t.mock.method(User, "findOne", async (filter) => {
    assert.deepEqual(filter, { phoneNumber });
    return { _id: "test-user", phoneNumber, firstname: "Existing", lastname: "User" };
  });
  const response = await invoke(loginWithFirebasePhone);
  assert.equal(response.statusCode, 200);
  assert.ok(response.body.token);
  assert.equal(response.body.data.phoneNumber, phoneNumber);
});

test("Firebase phone login rejects stale or non-phone sign-ins before looking up accounts", async (t) => {
  const verifier = t.mock.method(auth, "verifyIdToken", async () => ({
    ...claims,
    firebase: { sign_in_provider: "google.com" },
  }));
  t.mock.method(User, "findOne", () => assert.fail("must not look up an unverified number"));
  assert.equal((await invoke(loginWithFirebasePhone)).statusCode, 400);
  verifier.mock.mockImplementation(async () => ({ ...claims, auth_time: claims.auth_time - 601 }));
  assert.equal((await invoke(loginWithFirebasePhone)).statusCode, 400);
});

test("Firebase phone linking updates only the authenticated account", async (t) => {
  t.mock.method(auth, "verifyIdToken", async () => claims);
  t.mock.method(User, "findOne", (filter) => {
    assert.deepEqual(filter, { phoneNumber, _id: { $ne: "session-user" } });
    return { select: async () => null };
  });
  t.mock.method(User, "findOneAndUpdate", async (filter, update) => {
    assert.deepEqual(filter, { _id: "session-user", isBlocked: { $ne: true } });
    assert.deepEqual(update, { $set: { phoneNumber } });
    return { phoneNumber };
  });
  const response = await invoke(verifyFirebaseSessionPhone, { id: "session-user" });
  assert.equal(response.statusCode, 200);
  assert.equal(response.body.data.phoneNumber, phoneNumber);
});
