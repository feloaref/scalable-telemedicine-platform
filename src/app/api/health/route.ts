import { db } from "@/db";
import { sql } from "drizzle-orm";
import { withMetrics } from "@/lib/metrics";

export const dynamic = "force-dynamic";

async function healthHandler() {
  try {
    await db.execute(sql`select 1`);
    return Response.json({ ok: true });
  } catch {
    return Response.json({ ok: false }, { status: 500 });
  }
}

export const GET = withMetrics("GET", "/api/health", healthHandler);
