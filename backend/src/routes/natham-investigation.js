import { Router } from "express";
import { z } from "zod";
import { buildNathamInvestigation } from "../domain/natham-investigation.js";

const uuid = z.string().uuid();
const identifierSchema = z.object({
  source: z.enum([
    "natham_a_register", "natham_chitta", "natham_patta", "deed",
    "fmb", "tslr", "other"
  ]),
  system: z.enum([
    "natham_survey", "old_survey", "new_survey", "subdivision",
    "ward", "block", "town_survey", "patta_number", "document_number", "other"
  ]),
  rawValue: z.string().min(1).max(160).refine((value) => value.trim().length > 0)
}).strict();

const classificationEntrySchema = z.object({
  rawText: z.string().min(1).max(160).refine((value) => value.trim().length > 0),
  documentType: z.enum([
    "natham_a_register", "natham_chitta", "natham_adangal", "natham_patta",
    "settlement_register", "fmb_or_sketch", "town_survey_record", "deed", "other"
  ]),
  recordYear: z.number().int().min(1800).max(2100).optional(),
  columnOrRemark: z.string().max(160).optional(),
  sourcePage: z.number().int().min(1).max(10000).optional(),
  sourceState: z.enum(["original", "updated", "digitised", "transcribed", "unknown"]).default("unknown"),
  issuingOffice: z.string().trim().min(1).max(160).optional(),
  sourceReference: z.string().trim().min(1).max(500).optional()
}).strict();

const triageSchema = z.object({
  district: z.string().trim().min(1).max(100).optional(),
  taluk: z.string().trim().min(1).max(100).optional(),
  village: z.string().trim().min(1).max(120).optional(),
  localityType: z.enum(["village", "town", "municipality", "corporation", "chennai_city", "unknown"]).default("unknown"),
  classificationEntries: z.array(classificationEntrySchema).max(20).default([]),
  identifiers: z.array(identifierSchema).max(50).default([]),
  recordsAvailable: z.array(z.enum([
    "natham_a_register", "natham_chitta", "natham_adangal", "natham_patta",
    "settlement_or_assignment_order", "fmb_or_sketch", "town_survey_record",
    "registered_deed", "encumbrance_certificate", "tax_receipt",
    "court_order", "official_correlation_statement", "go221_copy", "go105_amendment_copy", "other"
  ])).max(20).default([]),
  issue: z.enum([
    "record_access", "missing_holder", "classification", "patta_transfer",
    "survey_boundary", "identifier_mismatch", "public_use",
    "competing_claim", "unknown"
  ]).default("unknown"),
  onlineRecordResult: z.enum(["not_checked", "found", "no_result", "service_not_supported"]).default("not_checked"),
  onlineSearch: z.object({
    serviceName: z.string().trim().min(1).max(160),
    searchedAt: z.string().datetime({ offset: true }),
    identifiersUsed: z.array(z.string().min(1).max(160)).min(1).max(10)
  }).strict().optional(),
  aRegisterHolder: z.enum(["present", "missing", "unknown"]).default("unknown"),
  chittaHolder: z.enum(["present", "missing", "unknown"]).default("unknown"),
  pattaPresent: z.boolean().default(false),
  taxReceiptOnly: z.boolean().default(false),
  publicUseReference: z.boolean().default(false),
  governmentClassificationClaim: z.boolean().default(false),
  conditionalOrderPresent: z.boolean().default(false),
  officialCorrelationPresent: z.boolean().default(false),
  go221Cited: z.boolean().default(false),
  officialGoCopyPresent: z.boolean().default(false),
  go105AmendmentCited: z.boolean().default(false),
  officialGo105CopyPresent: z.boolean().default(false),
  chennaiAreaApplicability: z.enum([
    "outside_chennai", "old_chennai_district_exempt_area",
    "post_2018_added_chennai_area", "unknown"
  ]).default("unknown"),
  competingClaim: z.boolean().default(false),
  courtCasePresent: z.boolean().default(false),
  stayPresent: z.boolean().default(false)
}).strict();

function sendNotFound(response) {
  response.status(404).json({
    error: { code: "NOT_FOUND", message: "The requested case was not found." }
  });
}

export function createNathamInvestigationRouter({ pool }) {
  const router = Router({ mergeParams: true });

  router.use((request, response, next) => {
    const parsed = uuid.safeParse(request.params.caseId);
    if (!parsed.success) {
      sendNotFound(response);
      return;
    }
    request.caseId = parsed.data;
    next();
  });

  router.post("/triage", async (request, response, next) => {
    const parsed = triageSchema.safeParse(request.body);
    if (!parsed.success) {
      response.status(400).json({
        error: {
          code: "VALIDATION_ERROR",
          message: "The Natham investigation details are invalid.",
          details: parsed.error.issues.map((issue) => ({
            field: issue.path.join("."),
            code: issue.code
          }))
        }
      });
      return;
    }

    try {
      const membership = await pool.query(
        `SELECT 1
         FROM app.case_members cm
         JOIN app.cases c ON c.id = cm.case_id
         WHERE cm.case_id = $1 AND cm.user_id = $2 AND c.status = 'active'`,
        [request.caseId, request.auth.userId]
      );
      if (!membership.rowCount) {
        sendNotFound(response);
        return;
      }
      response.json({ data: buildNathamInvestigation(parsed.data) });
    } catch (error) {
      next(error);
    }
  });

  return router;
}
