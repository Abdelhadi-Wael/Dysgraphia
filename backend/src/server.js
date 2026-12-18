import "dotenv/config"
import express from "express"
import mongoose from "mongoose"
import cors from "cors"
import helmet from "helmet"
import cookieParser from "cookie-parser"
import authRoutes from "./routes/authentication.js"

const app = express()

app.use(helmet())
app.use(cors({ origin: process.env.CLIENT_URL || true, credentials: true }))
app.use(express.urlencoded({ extended: false }))
app.use(express.json())
app.use(cookieParser())

app.get("/api/health", (req, res) => {
    res.status(200).json({ status: "OK" })
})

app.use("/api/auth", authRoutes);

try {
  await mongoose.connect(process.env.CONNECTION_STRING);
} catch (error) {
  console.error("Error connecting to MongoDB:", error);
  process.exit(1);
}

const PORT = process.env.PORT || 3036
app.listen(PORT, () => {
  console.log(`Server is running on port ${PORT}`)
})
