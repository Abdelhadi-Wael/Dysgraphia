import User from "../models/user.js";
import RefreshToken from "../models/refreshToken.js";
import { getRandomToken, hash, sendEmail } from "./helpers.js";
import bcrypt from "bcryptjs";

export async function forgotPassword(req, res) {
  const { email } = req.body ?? {};
  if (!email) {
    return res.status(400).json({ message: "Email is required." });
  }

  const user = await User.findOne({
    email: String(email).toLowerCase(),
  });

  if (user) {
    let resetToken = getRandomToken();
    user.resetTokenHash = hash(resetToken);
    user.resetTokenExpires = new Date(Date.now() + 60 * 60 * 1000);

    await user.save();

    if(process.env.NODE_ENV === "development") {
      console.log(`Reset link for ${email}: ${process.env.FRONTEND_RESET_URL}?token=${resetToken}`);
    } else {
      await sendEmail(
        email,
        "Khatty - Reset your password",
        `<!DOCTYPE html>
          <html lang="en">
              <head>
              <meta charset="UTF-8">
              <meta name="viewport" content="width=device-width, initial-scale=1.0">
              <title>Khatty - Reset your password</title>
              </head>
              <body style="margin:0; padding:24px 12px; background:#FAF8F5; font-family:Arial,Helvetica,sans-serif; color:#1B1C1A;">
                  <div style="display:flex; flex-direction:column; width:100%; max-width:576px; margin:0 auto;">
                      <div style="padding:32px; background:#FFFFFF; border:1px solid #D8D6D2; border-radius:16px;">

                          <h1 style="margin:0 0 8px; font-size:28px; line-height:36px;">Reset Your Password</h1>
                          <p style="margin:0 0 8px; font-size:14px; line-height:20px;">Hi ${user.username},</p>
                          <p style="margin:0 0 24px; font-size:14px; line-height:20px; color:#5B5F64;">
                            We received a request to reset the password for your Khatty account. Use the button below to choose a new password.
                          </p>

                          <div style="display:flex;">
                            <a href="${process.env.FRONTEND_RESET_URL}?token=${resetToken}" style="flex:1; display:block; text-align:center; padding:14px 24px; background:#13293D; border-radius:8px; font-size:14px; font-weight:bold; color:#FFFFFF; text-decoration:none;">Reset My Password</a>
                          </div>

                            <p>Button not working? Copy and paste this link into your browser:</p>
                            <a href="${process.env.FRONTEND_RESET_URL}?token=${resetToken}" style="color:#1F6777; word-break:break-all;">${process.env.FRONTEND_RESET_URL}?token=${resetToken}</a>

                          <div style="padding-top:16px; font-size:12px; line-height:18px; color:#5B5F64;">
                            <p style="margin:0 0 4px;">This reset link expires in 1 hour and can only be used once.</p>
                            <p style="margin:0;">If you did not request a password reset, you can safely ignore this email. Your current password will remain unchanged.</p>
                          </div>

                      </div>
                  </div>
              </body>
          </html>`,
      );
    }
  }

  return res.status(200).json({
    message:
      "If an account with that email exists, a password reset link has been sent.",
  });
}

export async function resetPassword(req, res) {
  const { token, newPassword } = req.body ?? {};
  if (!token || !newPassword) {
    return res.status(400).json({ message: "Token and new password are required." });
  }

  const user = await User.findOne({
    resetTokenHash: hash(String(token)),
    resetTokenExpires: { $gt: new Date() },
  });

  if (user) {
    user.password = await bcrypt.hash(String(newPassword), 10);
    user.resetTokenHash = undefined;
    user.resetTokenExpires = undefined;

    await user.save();
    await RefreshToken.deleteMany({ user: user._id });

    return res.status(200).json({
      message:
        "Your password has been reset. You can now log in with your new password.",
    });
  }

  return res.status(400).json({
    message: "Invalid or expired reset token.",
  });
}
