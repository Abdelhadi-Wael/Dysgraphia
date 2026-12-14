import { Router } from "express";
import rateLimit from "express-rate-limit";
import registerUser from "../auth/register.js";
import verifyEmail from "../auth/verifyEmail.js";
import { forgotPassword, resetPassword } from "../auth/forgotPassword.js";
import { login, refreshToken, logout } from "../auth/login.js";
import requireAuth from "../auth/requireAuth.js";
import User from "../models/user.js";

const router = Router();

const limiter = rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: 10,
    message: "Too many requests from this IP, please try again later."
});

router.post("/register", limiter, async (req, res) => await registerUser(req, res));
router.post("/verify-email", limiter, async (req, res) => await verifyEmail(req, res));
router.post("/forgot-password", limiter, async (req, res) => await forgotPassword(req, res));
router.post("/reset-password", limiter, async (req, res) => await resetPassword(req, res));

router.post("/login", limiter, login);
router.post("/refresh-token", limiter, refreshToken);
router.post("/logout", limiter, logout);

// Returns the logged-in user. Also an example of protecting a route.
router.get("/me", requireAuth, async (req, res) => {
    const user = await User.findById(req.user.id).select("username email role");
    if (!user) return res.status(404).json({ message: "User not found." });
    return res.status(200).json({ user: { id: user._id, username: user.username, email: user.email, role: user.role } });
});


export default router;