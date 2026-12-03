import { randomUUID } from "node:crypto";
import express from "express";
import cors from "cors";
import helmet from "helmet";
import { rateLimit } from "express-rate-limit";
import pinoHttp from "pino-http";
import { errorHandler, notFoundHandler } from "./middleware/error-handler.js";

export function createApp({ config, pool, logger }) {
  const app = express();

  app.disable("x-powered-by");
  app.use(helmet());
  app.use(pinoHttp({
    logger,
    genReqId: () => randomUUID(),
    customProps: (request) => ({ requestId: request.id }),
    redact: {
      paths: [
        "req.headers.authorization",
        "req.headers.cookie",
        "req.headers['x-api-key']"
      ],
      censor: "[REDACTED]"
    },
    autoLogging: {
      ignore: (request) => request.url?.startsWith("/health/") ?? false
    }
  }));

  app.use(cors({
    origin(origin, callback) {
      if (!origin || config.corsOrigins.includes(origin)) {
        callback(null, true);
        return;
      }
      callback(null, false);
    },
    methods: ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allowedHeaders: ["Content-Type", "Authorization", "X-Request-Id"],
    maxAge: 600
  }));

  app.use(express.json({ limit: "32kb", strict: true }));
  app.use(rateLimit({
    windowMs: 60_000,
    limit: 100,
    standardHeaders: "draft-8",
    legacyHeaders: false
  }));

  app.get("/health/live", (_request, response) => {
    response.status(200).json({ status: "alive" });
  });

  app.get("/health/ready", async (_request, response) => {
    try {
      await pool.query("SELECT 1");
      response.status(200).json({ status: "ready", dependencies: { database: "available" } });
    } catch {
      response.status(503).json({ status: "not_ready", dependencies: { database: "unavailable" } });
    }
  });

  app.get("/api/v1", (_request, response) => {
    response.status(200).json({
      name: "Tamil Nadu Land Intelligence API",
      version: "v1",
      status: "foundation"
    });
  });

  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}
