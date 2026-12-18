import { test, before, after, beforeEach } from "node:test";
import assert from "node:assert/strict";
import mongoose from "mongoose";
import request from "supertest";
import { MongoMemoryServer } from "mongodb-memory-server";

process.env.NODE_ENV = "test";
process.env.JWT_SECRET = "test-secret";

const { default: app } = await import("../src/app.js");
const { limiter } = await import("../src/routes/authentication.js");
const { default: User } = await import("../src/models/user.js");
const { default: RefreshToken } = await import("../src/models/refreshToken.js");
const { hash } = await import("../src/auth/helpers.js");

let mongo;
const api = request(app);
const creds = { username: "student01", email: "Parent@Example.com", password: "S3cure-pass" };

before(async () => {
  mongo = await MongoMemoryServer.create();
  await mongoose.connect(mongo.getUri());
  await User.init();
  await RefreshToken.init();
});

after(async () => {
  await mongoose.disconnect();
  await mongo.stop();
});

beforeEach(async () => {
  await User.deleteMany({});
  await RefreshToken.deleteMany({});
  await limiter.resetKey("::ffff:127.0.0.1");
  await limiter.resetKey("127.0.0.1");
  await limiter.resetKey("::1");
});

// Sets a known verify/reset token on the user, since emails are not sent in tests.
async function setToken(field, token, expiresInMs = 60_000) {
  await User.updateOne(
    { email: creds.email.toLowerCase() },
    { [`${field}TokenHash`]: hash(token), [`${field}TokenExpires`]: new Date(Date.now() + expiresInMs) },
  );
}

async function registerAndVerify() {
  await api.post("/api/auth/register").send(creds).expect(201);
  await setToken("verify", "v-token");
  await api.post("/api/auth/verify-email").send({ token: "v-token" }).expect(200);
}

async function login() {
  const res = await api.post("/api/auth/login").send({ email: creds.email, password: creds.password }).expect(200);
  const cookie = res.headers["set-cookie"].find((c) => c.startsWith("refreshToken="));
  return { accessToken: res.body.accessToken, cookie };
}

test("health check", async () => {
  const res = await api.get("/api/health").expect(200);
  assert.deepEqual(res.body, { status: "OK" });
});

test("register creates an unverified user with a hashed password", async () => {
  await api.post("/api/auth/register").send(creds).expect(201);
  const user = await User.findOne({ email: "parent@example.com" });
  assert.equal(user.isVerified, false);
  assert.notEqual(user.password, creds.password);
  assert.ok(user.verifyTokenHash);
});

test("register rejects missing fields and duplicates", async () => {
  await api.post("/api/auth/register").send({ email: "a@b.com" }).expect(400);
  await api.post("/api/auth/register").send(creds).expect(201);
  await api.post("/api/auth/register").send({ ...creds, username: "other" }).expect(400);
  await api.post("/api/auth/register").send({ ...creds, email: "other@x.com" }).expect(400);
});

test("verify-email rejects missing, wrong and expired tokens", async () => {
  await api.post("/api/auth/register").send(creds).expect(201);
  await api.post("/api/auth/verify-email").send({}).expect(400);
  await api.post("/api/auth/verify-email").send({ token: "wrong" }).expect(400);
  await setToken("verify", "old", -1000);
  await api.post("/api/auth/verify-email").send({ token: "old" }).expect(400);
});

test("login is blocked until the email is verified", async () => {
  await api.post("/api/auth/register").send(creds).expect(201);
  await api.post("/api/auth/login").send({ email: creds.email, password: creds.password }).expect(403);
});

test("login rejects missing fields and wrong credentials", async () => {
  await registerAndVerify();
  await api.post("/api/auth/login").send({ email: creds.email }).expect(400);
  await api.post("/api/auth/login").send({ email: creds.email, password: "nope" }).expect(401);
  await api.post("/api/auth/login").send({ email: "x@y.com", password: "nope" }).expect(401);
});

test("login returns an access token and an httpOnly refresh cookie", async () => {
  await registerAndVerify();
  const { accessToken, cookie } = await login();
  assert.ok(accessToken);
  assert.match(cookie, /HttpOnly/i);
  assert.match(cookie, /Path=\/api\/auth/);
});

test("/me needs a valid access token", async () => {
  await registerAndVerify();
  const { accessToken } = await login();
  await api.get("/api/auth/me").expect(401);
  await api.get("/api/auth/me").set("Authorization", "Bearer garbage").expect(401);
  const res = await api.get("/api/auth/me").set("Authorization", `Bearer ${accessToken}`).expect(200);
  assert.equal(res.body.user.email, "parent@example.com");
});

test("refresh token rotates and can only be used once", async () => {
  await registerAndVerify();
  const { cookie } = await login();
  await api.post("/api/auth/refresh-token").expect(401);
  const res = await api.post("/api/auth/refresh-token").set("Cookie", cookie).expect(200);
  assert.ok(res.body.accessToken);
  await api.post("/api/auth/refresh-token").set("Cookie", cookie).expect(401);
});

test("logout revokes the refresh token", async () => {
  await registerAndVerify();
  const { cookie } = await login();
  await api.post("/api/auth/logout").set("Cookie", cookie).expect(200);
  await api.post("/api/auth/refresh-token").set("Cookie", cookie).expect(401);
});

test("forgot-password sets a reset token for a known email", async () => {
  await registerAndVerify();
  await api.post("/api/auth/forgot-password").send({ email: creds.email }).expect(200);
  const user = await User.findOne({ email: "parent@example.com" });
  assert.ok(user.resetTokenHash);
});

test("forgot-password answers 200 for an unknown email", async () => {
  await api.post("/api/auth/forgot-password").timeout(1000).send({ email: "nobody@x.com" }).expect(200);
});

test("reset-password changes the password and the token works once", async () => {
  await registerAndVerify();
  await setToken("reset", "r-token");
  await api.post("/api/auth/reset-password").send({ token: "r-token", newPassword: "N3w-pass" }).expect(200);
  await api.post("/api/auth/reset-password").send({ token: "r-token", newPassword: "again" }).expect(400);
  await api.post("/api/auth/login").send({ email: creds.email, password: creds.password }).expect(401);
  await api.post("/api/auth/login").send({ email: creds.email, password: "N3w-pass" }).expect(200);
});

test("auth routes are rate limited to 10 requests per window", async () => {
  for (let i = 0; i < 10; i++) await api.post("/api/auth/forgot-password").send({ email: "nobody@x.com" }).expect(200);
  await api.post("/api/auth/forgot-password").send({ email: "nobody@x.com" }).expect(429);
});
