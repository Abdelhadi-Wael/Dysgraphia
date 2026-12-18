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
    port: Number(process.env.SMTP_PORT) || 587,
    secure: Number(process.env.SMTP_PORT) === 465,
    auth: {
        user: process.env.SMTP_USER,
        pass: process.env.SMTP_PASS
    }
}) : null;

async function sendViaMailjet(to, subject, html) {
    const auth = Buffer.from(
        `${process.env.MAILJET_API_KEY}:${process.env.MAILJET_SECRET_KEY}`
    ).toString("base64");

    const response = await fetch("https://api.mailjet.com/v3.1/send", {
        method: "POST",
        headers: {
            "Content-Type": "application/json",
            Authorization: `Basic ${auth}`,
        },
        body: JSON.stringify({
            Messages: [
                {
                    From: {
                        Email: process.env.EMAIL_FROM || "noreply@khatty.app",
                        Name: "Khatty",
                    },
                    To: [{ Email: to }],
                    Subject: subject,
                    HTMLPart: html,
                },
            ],
        }),
    });

    if (!response.ok) {
        const body = await response.text();
        throw new Error(`Mailjet error ${response.status}: ${body}`);
    }
}

export async function sendEmail(to, subject, html) {
    if (process.env.NODE_ENV === "development") {
        console.log(`Sending email to ${to}: ${subject}\n\n${html}`);
        return;
    }

    if (process.env.MAILJET_API_KEY && process.env.MAILJET_SECRET_KEY) {
        try {
            await sendViaMailjet(to, subject, html);
        } catch (error) {
            console.error("Error sending email via Mailjet:", error);
        }
        return;
    }

    if (!transporter) {
        console.error("Mail provider is not configured (set MAILJET_API_KEY/MAILJET_SECRET_KEY or SMTP_HOST).");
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