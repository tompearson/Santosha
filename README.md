# Santosha Pilates — project index

Dev hub for the Santosha embed + RAG stack ([github.com/tompearson/Santosha](https://github.com/tompearson/Santosha)). This repo tracks **git submodules** for the application code.

| Submodule | GitHub | Branch |
|-----------|--------|--------|
| [`documentation-helper/`](documentation-helper/) | [documentation-helper](https://github.com/tompearson/documentation-helper) | `site/santoshapilates` |
| [`Iframe/`](Iframe/) | [Iframe](https://github.com/tompearson/Iframe) | `main` |

Each submodule has its own `README.md`, remotes, and deploy targets (Render / Vercel).

## Table of contents

1. [Setup](#setup)
2. [Quick start (local demo)](#quick-start-local-demo)
3. [How they connect](#how-they-connect)
4. [Submodule workflow](#submodule-workflow)
5. [Troubleshooting](#troubleshooting)
6. [Where to read more](#where-to-read-more)

---

## Setup

**New clone (recommended):**

```bash
git clone --recurse-submodules https://github.com/tompearson/Santosha.git
cd Santosha
./scripts/verify-setup.sh
```

Or use [`scripts/clone.sh`](scripts/clone.sh) / [`scripts/clone.ps1`](scripts/clone.ps1).

**Migrate an existing folder** (plain clones next to this README): see **[SETUP.md](SETUP.md)**.

---

## Quick start (local demo)

From **Santosha root** (after both `.env` files exist — see [SETUP.md](SETUP.md)):

```bash
./scripts/init-local-env.sh          # first time: create .env from examples
./scripts/verify-setup.sh
./scripts/start-demo.sh --open
```

Windows (Git Bash): `./scripts/start-demo.sh`  
Windows (PowerShell): `.\scripts\start-demo.ps1 -Args --open`

Demo URL: **http://127.0.0.1:8780/demo/**

---

## How they connect

```text
Browser (iframe on Vercel or local /demo)
  → Iframe BFF (/api/query, secrets server-side)
    → documentation-helper RAG API on Render (or localhost:8000)
      → Pinecone + Gemini
```

Secrets (`GEMINI_API_KEY`, `RAG_SERVICE_SECRET`) live in Render / Vercel / local `.env` — never in browser JS.

---

## Submodule workflow

- **Day-to-day coding:** open `Iframe/` or `documentation-helper/` in the editor; commit and push inside those repos as usual.
- **Pin versions in this index:** after child pushes, run [`scripts/bump-submodules.sh`](scripts/bump-submodules.sh) and commit updated gitlinks in Santosha.
- **Agents:** see [AGENTS.md](AGENTS.md).

---

## Troubleshooting

| Symptom | Doc |
|---------|-----|
| Chroma not found / degraded `/health` | [TROUBLESHOOTING.md](TROUBLESHOOTING.md) |
| “Did not respond within 3 seconds” | [TROUBLESHOOTING.md](TROUBLESHOOTING.md) — restart demo after `.env` changes |
| Wrong branch / missing `rag_api.py` | [TROUBLESHOOTING.md](TROUBLESHOOTING.md) |
| Windows / pipenv / ports | [TROUBLESHOOTING.md](TROUBLESHOOTING.md) |

---

## Where to read more

| Topic | Doc |
|-------|-----|
| Clone, migrate, Windows, `.env` | [SETUP.md](SETUP.md) |
| Local dev pitfalls | [TROUBLESHOOTING.md](TROUBLESHOOTING.md) |
| Which vars go in which `.env` | [docs/ENV_LAYOUT.md](docs/ENV_LAYOUT.md) |
| Ingest, Pinecone, Render | `documentation-helper/CHEATSHEET.md` |
| HTTP API contract | `documentation-helper/docs/planning/RAG_API_CONTRACT.md` |
| Embed architecture | `Iframe/docs/ARCHITECTURE_NOTES.md` |
| Vercel deploy | `Iframe/docs/VERCEL.md` |