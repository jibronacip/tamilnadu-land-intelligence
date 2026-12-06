import { randomUUID } from "node:crypto";
import express from "express";
import cors from "cors";
import helmet from "helmet";
import { rateLimit } from "express-rate-limit";
import pinoHttp from "pino-http";
import { errorHandler, notFoundHandler } from "./middleware/error-handler.js";
import { createOidcAuthentication } from "./auth/oidc.js";
import { createCaseRouter } from "./routes/cases.js";
import { createParcelRouter } from "./routes/parcels.js";
import { createIdentifierCorrelationRouter } from "./routes/identifier-correlations.js";
import { createDocumentRouter } from "./routes/documents.js";
import { createDocumentDownloadRouter } from "./routes/document-downloads.js";
import { createDocumentDeletionRouter } from "./routes/document-deletions.js";
import { createExtractionRouter } from "./routes/extractions.js";
import { createNathamInvestigationRouter } from "./routes/natham-investigation.js";
import { createSpatialValidationRouter } from "./routes/spatial-validation.js";
import { createOfficialSourcesRouter } from "./routes/official-sources.js";

export function createApp({ config, pool, logger, storage = null, authenticate = createOidcAuthentication({ config, pool }) }) {
  const app = express();

  app.disable("x-powered-by");
  app.use(helmet());
  app.use(pinoHttp({
    logger,
    genReqId: () => randomUUID(),
    customProps: (request) => ({ requestId: request.id }),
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
    allowedHeaders: ["Content-Type", "Authorization", "X-Request-Id", "Idempotency-Key"],
    maxAge: 600
  }));

  app.use(express.json({ limit: "1mb", strict: true }));
  app.use((request, response, next) => {
    response.setHeader("X-Request-Id", request.id);
    next();
  });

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

  app.use("/api", rateLimit({
    windowMs: 60_000,
    limit: 100,
    standardHeaders: "draft-8",
    legacyHeaders: false
  }));

  app.use("/api/v1/sources", createOfficialSourcesRouter({ pool, storage, authenticate }));

  app.use(
    "/api/v1/cases/:caseId/documents",
    authenticate,
    createDocumentDownloadRouter({ pool, storage }),
    createDocumentDeletionRouter({ pool }),
    createExtractionRouter({ pool }),
    createDocumentRouter({ pool, storage })
  );
  app.use("/api/v1/cases/:caseId/natham-investigation", authenticate, createNathamInvestigationRouter({ pool }));
  app.use("/api/v1/cases/:caseId/identifier-correlations", authenticate, createIdentifierCorrelationRouter({ pool }));
  app.use("/api/v1/cases/:caseId/spatial-validation-reports", authenticate, createSpatialValidationRouter({ pool }));
  app.use("/api/v1/cases/:caseId/parcels", authenticate, createParcelRouter({ pool }));
  app.use("/api/v1/cases", authenticate, createCaseRouter({ pool, storage }));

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
