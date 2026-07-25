import { sendMagicLink } from "./actions";

export default async function LoginPage({
  searchParams,
}: {
  searchParams: Promise<{ sent?: string; error?: string }>;
}) {
  const { sent, error } = await searchParams;
  return (
    <div className="login">
      <h1>Hub</h1>
      <p className="sub" style={{ color: "var(--muted)", fontSize: 13 }}>
        Mission Control — founders only.
      </p>
      <form action={sendMagicLink}>
        <input
          type="email"
          name="email"
          placeholder="you@example.com"
          required
          autoFocus
        />
        <button type="submit">Send magic link</button>
      </form>
      <div className="msg">
        {sent && "Check your email for the sign-in link."}
        {error && "That email isn't on the allowlist."}
      </div>
    </div>
  );
}
