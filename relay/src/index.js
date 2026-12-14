/**
 * Anonymous bug-report relay for Go60 Overlay (Cloudflare Worker).
 *
 * The app POSTs { description, details } here; the worker files a GitHub issue with a bot token, so
 * reporters need no GitHub account and their identity never reaches GitHub. Nothing is stored or logged.
 *
 * Secrets / vars (see wrangler.toml):  GITHUB_TOKEN (fine-grained, Issues: read & write on one repo),
 * GITHUB_REPOSITORY ("owner/name"), optional RATE_LIMITER binding.
 */
const MAX_DESCRIPTION = 4000;
const MAX_DETAILS = 4000;

export default {
  async fetch(request, env) {
    if (request.method !== "POST") return reply(405, { error: "Use POST." });

    if (env.RATE_LIMITER) {
      const key = await sha256(request.headers.get("CF-Connecting-IP") ?? "unknown");
      const { success } = await env.RATE_LIMITER.limit({ key });
      if (!success) return reply(429, { error: "Too many reports. Please try again later." });
    }

    let report;
    try {
      report = await request.json();
    } catch {
      return reply(400, { error: "Expected JSON." });
    }
    const description = clean(report.description, MAX_DESCRIPTION);
    const details = clean(report.details, MAX_DETAILS);
    if (description.length < 3) return reply(400, { error: "Please describe what went wrong." });

    const issue = await fetch(`https://api.github.com/repos/${env.GITHUB_REPOSITORY}/issues`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${env.GITHUB_TOKEN}`,
        Accept: "application/vnd.github+json",
        "X-GitHub-Api-Version": "2022-11-28",
        "User-Agent": "go60-overlay-bug-relay",
      },
      body: JSON.stringify({
        title: `Bug report: ${String(report.description ?? "").trim().split("\n")[0].slice(0, 70).replaceAll("@", "@\u200b")}`,
        body: [
          description.split("\n").map((line) => `> ${line}`).join("\n"),
          details && `<details><summary>Technical details</summary>\n\n${details}\n\n</details>`,
          "_Sent anonymously from the app._",
        ].filter(Boolean).join("\n\n"),
        labels: ["bug"],
      }),
    });
    if (!issue.ok) return reply(502, { error: "GitHub didn't accept the report." });
    const { html_url: url } = await issue.json();
    return reply(201, { url });
  },
};

/** Trims, limits length and defuses @mentions and HTML so a report can't ping people or inject markup. */
function clean(value, limit) {
  return String(value ?? "")
    .trim()
    .slice(0, limit)
    .replaceAll("@", "@​")
    .replaceAll("<", "&lt;");
}

async function sha256(text) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

function reply(status, body) {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}
