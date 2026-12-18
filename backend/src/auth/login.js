import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import User from "../models/user.js";
import RefreshToken from "../models/refreshToken.js";
import { getRandomToken, hash } from "./helpers.js";

const ACCESS_TOKEN_TTL = "15m";
const REFRESH_TOKEN_TTL_MS = 7 * 24 * 60 * 60 * 1000; // 7 days
const REFRESH_COOKIE = "refreshToken";

const isProduction = process.env.NODE_ENV === "production";

const cookieOptions = {
  httpOnly: true,
  secure: isProduction,
  sameSite: isProduction ? "none" : "lax",
  path: "/api/auth",
};

function signAccessToken(user) {
  return jwt.sign({ sub: user._id.toString(), role: user.role }, process.env.JWT_SECRET, {
    expiresIn: ACCESS_TOKEN_TTL,
  });
}

// Issues a new access token in the body and a new refresh token in an httpOnly cookie.
async function sendTokens(res, user) {
  const refreshToken = getRandomToken();
  await RefreshToken.create({
    user: user._id,
    tokenHash: hash(refreshToken),
    expiresAt: new Date(Date.now() + REFRESH_TOKEN_TTL_MS),
  });

  res.cookie(REFRESH_COOKIE, refreshToken, { ...cookieOptions, maxAge: REFRESH_TOKEN_TTL_MS });

  return res.status(200).json({
    accessToken: signAccessToken(user),
    user: { id: user._id, username: user.username, email: user.email, role: user.role },
  });
}

export async function login(req, res) {
  const { email, password } = req.body ?? {};

  if (!email || !password) {
    return res.status(400).json({ message: "Email and password are required." });
  }

  const user = await User.findOne({ email: String(email).toLowerCase() });
  const passwordOk = user && (await bcrypt.compare(String(password), user.password));

  if (!passwordOk) {
    return res.status(401).json({ message: "Invalid email or password." });
  }

  if (!user.isVerified) {
    return res.status(403).json({ message: "Please verify your email before logging in." });
  }

  return sendTokens(res, user);
}

export async function refreshToken(req, res) {
  const token = req.cookies?.[REFRESH_COOKIE];
  if (!token) {
    return res.status(401).json({ message: "No refresh token." });
  }

  // Rotate: each refresh token can be used once.
  const stored = await RefreshToken.findOneAndDelete({
    tokenHash: hash(token),
    expiresAt: { $gt: new Date() },
  });

  const user = stored && (await User.findById(stored.user));
  if (!user) {
    res.clearCookie(REFRESH_COOKIE, cookieOptions);
    return res.status(401).json({ message: "Invalid or expired refresh token." });
  }

  return sendTokens(res, user);
}

export async function logout(req, res) {
  const token = req.cookies?.[REFRESH_COOKIE];
  if (token) {
    await RefreshToken.deleteOne({ tokenHash: hash(token) });
  }

  res.clearCookie(REFRESH_COOKIE, cookieOptions);
  return res.status(200).json({ message: "Logged out." });
}
