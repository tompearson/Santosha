# AGENTS.md — Santosha index repo

This repo is the **dev hub** for Santosha Pilates. Application code lives in **submodules**, not in the index root.

## Layout

| Path | Work here for… |
|------|----------------|
| [`documentation-helper/`](documentation-helper/) | RAG API, ingest, Render, Chroma/Pinecone |
| [`Iframe/`](Iframe/) | Embed UI, BFF, Vercel |
| [`scripts/`](scripts/) | Clone, verify, start local demo, submodule bump helpers |

Open the **submodule folder** in Cursor when editing that codebase (each has its own `AGENTS.md`).

## Local demo

From Santosha root:

```bash
./scripts/verify-setup.sh
./scripts/start-demo.sh
```

Do not duplicate orchestration in the index repo beyond `scripts/start-demo.sh`.

## Git rules

- **Never commit** `.env` or secrets.
- **Feature work:** commit and push inside `documentation-helper` or `Iframe`.
- **Index commits:** update submodule gitlinks when recording a known-good pair of SHAs (releases, onboarding); use `./scripts/bump-submodules.sh` as a checklist.
- `documentation-helper` must stay on branch **`site/santoshapilates`** for Santosha work.

## Branches

| Submodule | Branch |
|-----------|--------|
| documentation-helper | `site/santoshapilates` |
| Iframe | `main` |

Wrong branch on doc-helper → missing `rag_api.py`; `verify-setup.sh` and `start-demo.sh` will fail with hints.

## Local dev pitfalls (tell the user)

1. **`documentation-helper/.env` required** — not just `Iframe/.env`. Missing doc `.env` → Chroma default → `Chroma not found at chroma_db_santoshapilates`.
2. **Two `.env` files** — vector keys in doc-helper; BFF keys in Iframe; matching `RAG_SERVICE_SECRET`.
3. **`EMBED_QUERY_TIMEOUT_SECONDS`** — use 45+, never single-digit; after changes run `./scripts/start-demo.sh --kill` and hard-refresh the browser.
4. **Windows** — Git Bash + `./scripts/start-demo.sh`; see [TROUBLESHOOTING.md](TROUBLESHOOTING.md).