import { getRandomToken, sendEmail, hash } from "./helpers.js";
import User from "../models/user.js";
import bcrypt from "bcryptjs";

const registerUser = async (req, res) => {
  const { username, email, password } = req.body;

  if (!username || !email || !password) {
    return res
      .status(400)
      .json({ message: "Username, email, and password are required." });
  }

  const alreadyExists = await User.findOne({ $or: [{ email: email.toLowerCase() }, { username }]});
  if (alreadyExists) {
    return res
      .status(400)
      .json({ message: "User with this email or username already exists." });
  }

  const verifyToken = getRandomToken();

  await User.create({
    username,
    email: email.toLowerCase(),
    password: await bcrypt.hash(password, 10),
    isVerified: false,
    verifyTokenHash: hash(verifyToken),
    verifyTokenExpires: new Date(Date.now() + 24 * 60 * 60 * 1000), // 24 hours
  });

  await sendEmail(
    email,
    "Verify your email",
    `<!DOCTYPE html>
    <html lang="en">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Dysgraphia - Verify your email</title>
        </head>
        <body style="margin:0; padding:24px 12px; background:#FAF8F5; font-family:Arial,Helvetica,sans-serif; color:#1B1C1A;">
            <div style="display:flex; flex-direction:column; width:100%; max-width:576px; margin:0 auto;">
                <div style="padding:32px; background:#FFFFFF; border:1px solid #D8D6D2; border-radius:16px;">

                    <h1 style="margin:0 0 8px; font-size:28px; line-height:36px;">Verify Your Email Address</h1>
                    <p style="margin:0 0 8px; font-size:14px; line-height:20px;">Hi ${username},</p>
                    <p style="margin:0 0 24px; font-size:14px; line-height:20px; color:#5B5F64;">
                      Welcome to Dysgraphia! Please confirm your email address to activate your account and start practicing handwriting.
                    </p>

                    <div style="display:flex;">
                      <a href="${process.env.FRONTEND_VERIFY_URL}?token=${verifyToken}" style="flex:1; display:block; text-align:center; padding:14px 24px; background:#13293D; border-radius:8px; font-size:14px; font-weight:bold; color:#FFFFFF; text-decoration:none;">Verify My Email</a>
                    </div>

                      <p>Button not working? Copy and paste this link into your browser:</p>
                      <a href="${process.env.FRONTEND_VERIFY_URL}?token=${verifyToken}" style="color:#1F6777; word-break:break-all;">${process.env.FRONTEND_VERIFY_URL}?token=${verifyToken}</a>

                    <div style="padding-top:16px; font-size:12px; line-height:18px; color:#5B5F64;">
                      <p style="margin:0 0 4px;">This verification link expires in 24 hours.</p>
                      <p style="margin:0;">If you did not create a Dysgraphia account, you can safely ignore this email.</p>
                    </div>

                </div>
            </div>
        </body>
    </html>`
  );

  return res.status(201).json({
    message:
      "User registered successfully. Please check your email to verify your account.",
  });
};

export default registerUser;
