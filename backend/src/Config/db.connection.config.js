import { setServers } from "node:dns";
import mongoose from "mongoose";

let connectionPromise;

const connectDB = async () => {
  if (mongoose.connection.readyState === 1) return mongoose;
  if (!process.env.DATABASE_URL) throw new Error("DATABASE_URL is not configured");
  if (!connectionPromise) {
    const dnsServers = process.env.MONGODB_DNS_SERVERS?.trim();
    if (dnsServers && process.env.DATABASE_URL.startsWith("mongodb+srv://")) {
      setServers(dnsServers.split(",").map((server) => server.trim()));
    }
    connectionPromise = mongoose.connect(process.env.DATABASE_URL, {
      serverSelectionTimeoutMS: 10000,
    }).catch((error) => {
      connectionPromise = undefined;
      throw error;
    });
  }
  return connectionPromise;
};

export { connectDB };
