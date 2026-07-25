import { createClient } from "@supabase/supabase-js";
import { NextResponse, type NextRequest } from "next/server";
import { personForKey } from "@/lib/hook-auth";

// The only write path into Hub. Hooks call it with a per-person bearer key;
// the key both authenticates and identifies the person. Writes use the
// service role (past RLS) — so this key check IS the security boundary.

function admin() {
  return createClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.SUPABASE_SERVICE_ROLE_KEY!,
    { auth: { persistSession: false } },
  );
}

export async function POST(request: NextRequest) {
  const key = request.headers.get("authorization")?.replace(/^Bearer\s+/i, "");
  const person = personForKey(key);
  if (!person) {
    return NextResponse.json({ error: "unauthorized" }, { status: 401 });
  }

  const body = await request.json().catch(() => null);
  if (!body || typeof body !== "object") {
    return NextResponse.json({ error: "bad request" }, { status: 400 });
  }

  const { table, project } = body as Record<string, unknown>;
  if (typeof project !== "string" || !project) {
    return NextResponse.json({ error: "project required" }, { status: 400 });
  }

  const db = admin();

  if (table === "activity") {
    const { kind, detail } = body as { kind?: string; detail?: string };
    if (!["commit", "session_start", "session_end", "prompt", "done"].includes(kind ?? "")) {
      return NextResponse.json({ error: "bad kind" }, { status: 400 });
    }
    const { error } = await db
      .from("activity")
      .insert({ project, person, kind, detail: detail ?? null });
    if (error) return NextResponse.json({ error: error.message }, { status: 500 });
    return NextResponse.json({ ok: true });
  }

  if (table === "sessions") {
    const { summary, branch, started_at } = body as {
      summary?: string;
      branch?: string;
      started_at?: string;
    };
    if (typeof summary !== "string" || !summary.trim()) {
      return NextResponse.json({ error: "summary required" }, { status: 400 });
    }
    const { error } = await db.from("sessions").insert({
      project,
      person,
      summary,
      branch: branch ?? null,
      started_at: started_at ?? null,
    });
    if (error) return NextResponse.json({ error: error.message }, { status: 500 });
    return NextResponse.json({ ok: true });
  }

  return NextResponse.json({ error: "unknown table" }, { status: 400 });
}
