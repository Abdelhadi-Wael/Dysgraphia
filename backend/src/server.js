import "dotenv/config"
import mongoose from "mongoose"
import app from "./app.js"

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
