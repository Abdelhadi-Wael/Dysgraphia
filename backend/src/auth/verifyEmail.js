import User from "../models/user.js";
import { hash } from "./helpers.js";

export default async function verifyEmail(req, res) {
    const { token } = req.body;
    if (!token) return res.status(400).json({ message: "Token is required." });
    
    const user = await User.findOne({ verifyTokenHash: hash(token), verifyTokenExpires: { $gt: new Date() } });
    if (!user) return res.status(400).json({ message: "Token is invalid or expired." });

    user.isVerified = true;
    user.verifyTokenHash = undefined;
    user.verifyTokenExpires = undefined;
    await user.save();

    return res.status(200).json({ message: "Email verified successfully." });
}