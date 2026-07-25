import { createClient } from "@/lib/supabase/server";
import Dashboard from "./dashboard";

export const dynamic = "force-dynamic";

export type Session = {
  id: number;
  project: string;
  person: string;
  summary: string;
  branch: string | null;
  started_at: string | null;
  ended_at: string;
};

export type Activity = {
  id: number;
  project: string;
  person: string;
  kind: "commit" | "session_start" | "session_end" | "prompt" | "done";
  detail: string | null;
  created_at: string;
};

export default async function Home() {
  const supabase = await createClient();
  const [{ data: sessions }, { data: activity }] = await Promise.all([
    supabase
      .from("sessions")
      .select("*")
      .order("ended_at", { ascending: false })
      .limit(50),
    supabase
      .from("activity")
      .select("*")
      .order("created_at", { ascending: false })
      .limit(100),
  ]);

  return (
    <Dashboard
      initialSessions={(sessions as Session[]) ?? []}
      initialActivity={(activity as Activity[]) ?? []}
    />
  );
}
