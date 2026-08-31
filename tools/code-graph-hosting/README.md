# Get Estimates Code Graph Hosting

This folder supports the dedicated Firebase Hosting address for Codebase Memory. The active production route runs the native Codebase Memory Linux server through the isolated `codebaseMemoryProxy` HTTPS function. It does not replace or modify the customer website.

The earlier encrypted static viewer remains under `public/` as a fallback. The active Hosting target points to `native-public/` and rewrites requests to the native server.

## Export

With Codebase Memory running at `http://127.0.0.1:9749`:

```powershell
node tools/code-graph-hosting/export-snapshot.mjs
```

The command prints a newly generated URL-fragment key. `public/graph.enc` and `public/snapshot.json` are deployment artifacts and are intentionally ignored by Git.

## Deploy

```powershell
npx firebase-tools deploy --only hosting:code-graph --project get-estimates-pk
```

Open `https://get-estimates-code-graph.web.app/#key=FRAGMENT_KEY`. The browser submits the fragment key once to the protected `__auth` endpoint, receives a signed HTTP-only `__session` cookie, removes the fragment from the address bar, and then loads the native interface. The key is stored as a Firebase function secret and is not embedded in the deployed client files.

## Native runtime assets

The function deployment expects the official Linux runtime plus one or more generated, Git-ignored project databases under `backend/firebase/functions/assets/codebase-memory/`:

- `backend/firebase/functions/assets/codebase-memory/codebase-memory-mcp`
- `backend/firebase/functions/assets/codebase-memory/*.db`

Use the official Codebase Memory v0.10.8 Linux AMD64 portable UI binary. The function copies every bundled project database into its writable temporary cache and starts the native multi-project server on an internal port. Only the dedicated Firebase graph target is forwarded to this function.
