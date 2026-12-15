# Santosha local dev — troubleshooting

Quick fixes for issues hit during first-time setup (especially **Windows**). Run checks from **Santosha repo root** in **Git Bash** unless noted.

## Before you debug

```bash
./scripts/verify-setup.sh
```

Fix any **ERROR** lines before chasing UI symptoms.

---

## Two `.env` files (most common mistake)

| File | Who reads it | Must contain |
|------|----------------|--------------|
| **`documentation-helper/.env`** | `uvicorn` / RAG API | `GEMINI_API_KEY`, `TAVILY_API_KEY`, `VECTOR_STORE`, Pinecone *or* Chroma vars, `RAG_SERVICE_SECRET` |
| **`Iframe/.env`** | `dev_server.py` / BFF only | `RAG_API_URL`, `RAG_SERVICE_SECRET`, optional `EMBED_QUERY_TIMEOUT_SECONDS` |

The RAG process **does not** read `Iframe/.env`. Putting Pinecone/Gemini keys only in Iframe causes wrong backend defaults.

**Setup once:**

```bash
cp documentation-helper/.env.example documentation-helper/.env
cp Iframe/.env.example Iframe/.env
# Fill keys; RAG_SERVICE_SECRET must match in both files
```

Copy vector/API keys into **documentation-helper** only. Iframe only needs BFF/proxy settings. Full variable list: [docs/ENV_LAYOUT.md](docs/ENV_LAYOUT.md).

---

## `Chroma not found at chroma_db_santoshapilates`

**Meaning:** Local RAG is in **Chroma** mode but the on-disk index was never built (or `documentation-helper/.env` is missing, so the app defaulted to Chroma).

**Fix A — use Pinecone locally (usual for this project):**

In `documentation-helper/.env`:

```env
VECTOR_STORE=pinecone
PINECONE_API_KEY=...
INDEX_NAME_GEMINI=santoshapilates-gemini
PINECONE_READ_NAMESPACE=live
```

Restart RAG: `./scripts/start-demo.sh --kill` then `./scripts/start-demo.sh`.  
`curl -s http://127.0.0.1:8000/health` should show `"vectorStore":"pinecone"` and `"status":"ok"`.

**Fix B — local Chroma:**

```env
VECTOR_STORE=chroma
```

```bash
cd documentation-helper
python -m pipenv run python ingestion_gemini.py
```

Wait for **All batches processed successfully**, then restart the demo script.

---

## `The assistant did not respond within 3 seconds`

**Meaning:** Chat **browser/BFF timeout** — not Cursor. Almost always `EMBED_QUERY_TIMEOUT_SECONDS` too low and/or **embed server not restarted** after changing `.env`.

1. In **`Iframe/.env`**, use **45** or higher (not `3` — RAG often needs 10–45s):

   ```env
   EMBED_QUERY_TIMEOUT_SECONDS=45
   ```

2. **Restart embed** (`.env` is read only at process start):

   ```bash
   ./scripts/start-demo.sh --kill
   ./scripts/start-demo.sh
   ```

3. **Hard-refresh** the browser (Ctrl+Shift+R) on `http://127.0.0.1:8780/demo/`.

4. Confirm injection (should **not** show `3000`):

   ```bash
   curl -s http://127.0.0.1:8780/embed/ | grep EMBED_QUERY_TIMEOUT_MS
   ```

   Expect: `EMBED_QUERY_TIMEOUT_MS=45000` for a 45s setting.

`start-demo.sh` logs `Query timeout (browser): …` on startup when embed comes up.

---

## `Could not import module rag_api` / missing `rag_api.py`

`documentation-helper` is on the wrong branch (e.g. `main`).

```bash
git -C documentation-helper checkout site/santoshapilates
```

Submodules: clone with `git clone --recurse-submodules` or `git submodule update --init --recursive`.

---

## Windows: pipenv / python / bash

| Symptom | Fix |
|---------|-----|
| `pipenv not on PATH` | `python -m pip install --user pipenv` or use Git Bash; `start-demo.sh` also tries `python -m pipenv` |
| `python3` opens Microsoft Store | Install Python 3.12 (`winget install Python.Python.3.12`); use Git Bash, not WSL unless a distro is installed |
| Port 8000/8780 in use | `./scripts/start-demo.sh --kill` |
| Script uses Linux-only tools | Use **`./scripts/start-demo.sh`** from Santosha (handles `netstat`/`taskkill` on Windows) |

PowerShell: `.\scripts\start-demo.ps1 -Args --open` (requires Git for Windows).

---

## `documentation-helper` Pipfile wants Python 3.11

Warning only for local dev on 3.12. Install deps with explicit Python:

```bash
cd documentation-helper
python -m pipenv --python "$(which python)" install
```

---

## Submodule / clone

| Symptom | Fix |
|---------|-----|
| Empty `documentation-helper/` or `Iframe/` | `git submodule update --init --recursive` |
| verify-setup fails on submodule | Same as above; see [SETUP.md](SETUP.md) |
| Pushed child repo, index out of date | `./scripts/bump-submodules.sh` then commit gitlinks in Santosha |

---

## Production (Vercel / Render)

Local `.env` does **not** apply to Render or Vercel. Timeout and `VECTOR_STORE=pinecone` must be set in each host’s dashboard. See `Iframe/docs/VERCEL.md` and `documentation-helper/docs/planning/RENDER_GIT_DEPLOY.md`.