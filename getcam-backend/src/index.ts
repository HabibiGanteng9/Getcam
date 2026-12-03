import app from "./app.js";
import pool from "./config/database.ts";
import "dotenv/config";

const PORT = Number(process.env.PORT) || 3000;

const startServer = async () => {
  try {
    const connection = await pool.getConnection();

    console.log("Database connected successfully!");

    connection.release();

    app.listen(PORT, "0.0.0.0", () => {
      console.log(`GetCam server running on port ${PORT}`);
    });
  } catch (error) {
    console.error("Database connection failed:", error);
  }
};

startServer();
