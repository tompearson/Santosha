# Santosha — setup and submodules

## Fresh clone

```bash
git clone --recurse-submodules https://github.com/tompearson/Santosha.git
cd Santosha
./scripts/verify-setup.sh
```

If you already cloned without submodules:

```bash
git submodule update --init --recursive
```

## Local `.env` (two files — both required)

```bash
./scripts/init-local-env.sh    # creates .env from examples if missing
```

| File | Purpose |
|------|---------|
| `documentation-helper/.env` | RAG API: Gemini, Tavily, `VECTOR_STORE`, Pinecone/Chroma, `RAG_SERVICE_SECRET` |
| `Iframe/.env` | BFF only: `RAG_API_URL`, `RAG_SERVICE_SECRET`, `EMBED_QUERY_TIMEOUT_SECONDS` (use **45**, not 3) |

`RAG_SERVICE_SECRET` must be **identical** in both.  
**Do not** put vector-store keys only in `Iframe/.env` — uvicorn never reads that file.

```bash
./scripts/verify-setup.sh
```

Never commit `.env` files. Variable cheat sheet: **[docs/ENV_LAYOUT.md](docs/ENV_LAYOUT.md)**. Problem symptoms: **[TROUBLESHOOTING.md](TROUBLESHOOTING.md)**.

## Prerequisites

- **Python 3.11+** (3.12 is fine for local dev; Pipfile may warn about 3.11)
- **pipenv:** `python -m pip install --user pipenv`
- **documentation-helper deps:** `cd documentation-helper && python -m pipenv install` (see that repo’s README)
- **Windows:** [Git for Windows](https://git-scm.com/download/win) for Bash; use `./scripts/start-demo.sh` or `start-demo.ps1`

## Migrate from plain clones

If you previously had separate `git clone` folders under Santosha:

1. Save secrets: copy `documentation-helper/.env` and `Iframe/.env` somewhere safe.
2. Remove or move aside the old `documentation-helper/` and `Iframe/` directories (they must not exist when adding submodules).
3. From Santosha root:

   ```bash
   git submodule add -b site/santoshapilates \
     https://github.com/tompearson/documentation-helper.git documentation-helper
   git submodule add -b main \
     https://github.com/tompearson/Iframe.git Iframe
   git submodule update --init --recursive
   ```

4. Restore `.env` into the submodule directories.
5. `cd documentation-helper && pipenv install` if the venv is new.

## Working inside a submodule

Submodules often start on a **detached HEAD** at the pinned commit. That is normal.

```bash
cd documentation-helper
git checkout site/santoshapilates
# edit, commit, push to origin
```

```bash
cd Iframe
git checkout main
# edit, commit, push to origin
```

## Two-step commit (child + index)

1. Push your change from `documentation-helper` or `Iframe`.
2. In Santosha root: `git add documentation-helper Iframe` and commit to record new SHAs.

Helper: `./scripts/bump-submodules.sh`

## Bump to latest remote branch (optional)

Only when you intentionally want to move the pin:

```bash
git submodule update --remote documentation-helper
git submodule update --remote Iframe
git add documentation-helper Iframe
git commit -m "Bump submodule pointers"
```

## Local demo

```bash
./scripts/start-demo.sh              # start or reuse RAG + embed
./scripts/start-demo.sh --open         # open /demo/ in browser
./scripts/start-demo.sh --kill         # free ports 8000 and 8780 first
```

Legacy entry (delegates to Santosha): `Iframe/scripts/start-local-demo.sh`

## After changing `.env` or timeout

Environment variables load **only when each process starts**. Always:

```bash
./scripts/start-demo.sh --kill
./scripts/start-demo.sh --open
```

Hard-refresh the browser (Ctrl+Shift+R) on `/demo/` if the chat still shows an old timeout message.