import crypto from "node:crypto";
import nodemailer from "nodemailer";

export function getRandomToken() {
    return crypto.randomBytes(32).toString("hex");
}

export function hash(token) {
  return crypto.createHash('sha256').update(token).digest('hex');
}

// MAIL
const transporter = process.env.SMTP_HOST ? nodemailer.createTransport({
    host: process.env.SMTP_HOST,
    port: process.env.SMTP_PORT,
    secure: true,
    auth: {
        user: process.env.SMTP_USER,
        pass: process.env.SMTP_PASS
    }
}) : null;

export async function sendEmail(to, subject, html) {
    if(process.env.NODE_ENV === "development") {
        console.log(`Sending email to ${to}: ${subject}\n\n${html}`);
        return;
    }

    if (!transporter) {
        console.error("SMTP transporter is not configured.");
        return;
    }

    try {
        await transporter.sendMail({
            from: process.env.EMAIL_FROM,
            to,
            subject,
            html
        });
    } catch (error) {
        console.error("Error sending email:", error);
    }
}