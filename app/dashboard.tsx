"use client";

import { useEffect, useMemo, useState } from "react";
import { createClient } from "@/lib/supabase/client";
import type { Session, Activity } from "./page";

// ponytail: two founders, hardcoded. Add a people table if this ever grows.
const PEOPLE = ["Sahid", "Ansh"];

function timeAgo(iso: string) {
  const s = Math.floor((Date.now() - new Date(iso).getTime()) / 1000);
  if (s < 60) return "just now";
  if (s < 3600) return `${Math.floor(s / 60)}m ago`;
  if (s < 86400) return `${Math.floor(s / 3600)}h ago`;
  return `${Math.floor(s / 86400)}d ago`;
}

// Live if the person's latest session_start is newer than their latest
// session_end (or they have a start and no end yet).
function presence(activity: Activity[], person: string) {
  const mine = activity.filter((a) => a.person === person);
  const start = mine.find((a) => a.kind === "session_start");
  const end = mine.find((a) => a.kind === "session_end");
  if (!start) return null;
  if (end && new Date(end.created_at) >= new Date(start.created_at)) return null;
  return start; // detail = "BullSense · branch main"
}

export default function Dashboard({
  initialSessions,
  initialActivity,
}: {
  initialSessions: Session[];
  initialActivity: Activity[];
}) {
  const [sessions, setSessions] = useState(initialSessions);
  const [activity, setActivity] = useState(initialActivity);

  // ponytail: Supabase Realtime won't verify this project's ES256 JWTs on the
  // websocket, so postgres_changes never reaches an authenticated subscriber
  // (verified live; it's a Supabase infra gap, not our code). A 4s poll on the
  // already-working authenticated REST path "updates without refresh" for two
  // people. Swap back to .channel()/postgres_changes if Realtime-over-ES256 lands.
  useEffect(() => {
    const supabase = createClient();
    let alive = true;
    const poll = async () => {
      const [s, a] = await Promise.all([
        supabase.from("sessions").select("*").order("ended_at", { ascending: false }).limit(50),
        supabase.from("activity").select("*").order("created_at", { ascending: false }).limit(100),
      ]);
      if (!alive) return;
      if (s.data) setSessions(s.data as Session[]);
      if (a.data) setActivity(a.data as Activity[]);
    };
    const id = setInterval(poll, 4000);
    return () => {
      alive = false;
      clearInterval(id);
    };
  }, []);

  // Feed = session summaries + per-turn activity (prompt / done / commit),
  // newest first. session_start/session_end drive presence only, not the feed.
  const FEED_KINDS = ["commit", "prompt", "done"];
  const feed = useMemo(() => {
    const items = [
      ...sessions.map((s) => ({ kind: "session" as const, at: s.ended_at, s })),
      ...activity
        .filter((a) => FEED_KINDS.includes(a.kind))
        .map((a) => ({ kind: "activity" as const, at: a.created_at, a })),
    ];
    return items.sort((x, y) => (x.at < y.at ? 1 : -1));
  }, [sessions, activity]);

  return (
    <div className="wrap">
      <div className="topbar">
        <h1>Hub</h1>
        <a className="sub" href="/logout">
          Sign out
        </a>
      </div>

      <div className="cards">
        {PEOPLE.map((person) => {
          const live = presence(activity, person);
          return (
            <div className="card" key={person}>
              <div className="name">
                <span className={`dot ${live ? "live" : ""}`} />
                {person}
              </div>
              <div className="status">
                {live
                  ? (live.detail ?? "working") + " · " + timeAgo(live.created_at)
                  : "offline"}
              </div>
            </div>
          );
        })}
      </div>

      <div className="feed">
        <h2>Feed</h2>
        {feed.length === 0 && (
          <div className="empty">
            No activity yet. Start a Claude Code session on a tracked project.
          </div>
        )}
        {feed.map((item) =>
          item.kind === "session" ? (
            <div className="item" key={`s${item.s.id}`}>
              <div className="meta">
                <span className="tag session">summary</span>
                <strong>{item.s.person}</strong>
                <span>{item.s.project}</span>
                {item.s.branch && <span>· {item.s.branch}</span>}
                <span>· {timeAgo(item.s.ended_at)}</span>
              </div>
              <div className="body">{item.s.summary}</div>
            </div>
          ) : (
            <div className="item" key={`a${item.a.id}`}>
              <div className="meta">
                <span className={`tag ${item.a.kind}`}>{item.a.kind}</span>
                <strong>{item.a.person}</strong>
                <span>{item.a.project}</span>
                <span>· {timeAgo(item.a.created_at)}</span>
              </div>
              <div className="body">{item.a.detail}</div>
            </div>
          ),
        )}
      </div>
    </div>
  );
}
