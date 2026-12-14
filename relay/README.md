# Bug-report relay

Lets people report bugs from the app without a GitHub account. The app sends the report here, and this
Cloudflare Worker files the GitHub issue with a bot token. Nothing is stored or logged; IP addresses
are only used (hashed) for rate limiting.

## Deploy (once, about 5 minutes)

1. Create a **fine-grained GitHub token**: GitHub → Settings → Developer settings → Fine-grained
   tokens → only this repository → *Issues: Read and write*. Nothing else.
2. Deploy (needs a free Cloudflare account):
   ```sh
   cd relay
   npx wrangler login
   npx wrangler secret put GITHUB_TOKEN     # paste the token
   npx wrangler deploy                      # prints the worker URL
   ```
3. Build the app with that URL: `BUG_REPORT_URL=https://go60-overlay-bug-relay.<you>.workers.dev scripts/build-app.sh`

Without `BUG_REPORT_URL`, **Report a Bug…** falls back to opening a pre-filled issue on GitHub.
