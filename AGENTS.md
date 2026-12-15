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