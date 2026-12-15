# Local environment variables (two files)

Secrets stay **gitignored**. Copy from each submodule’s `.env.example`, then fill values.

## `documentation-helper/.env`

Read by: **uvicorn** (`rag_api`), **`ingestion_gemini.py`**, **Streamlit** (`main_gemini.py`).

| Variable | Purpose |
|----------|---------|
| `GEMINI_API_KEY` | Embeddings + chat (or `GOOGLE_API_KEY`) |
| `TAVILY_API_KEY` | Site crawl / extract during ingest |
| `VECTOR_STORE` | `pinecone` (prod-style local) or `chroma` (disk) |
| `CHROMA_DIR` | Local Chroma folder when `VECTOR_STORE=chroma` |
| `PINECONE_API_KEY` | Required when `VECTOR_STORE=pinecone` |
| `INDEX_NAME_GEMINI` | Pinecone index name |
| `PINECONE_INGEST_NAMESPACE` | Target namespace for **writes** (new dated name each recrawl) |
| `PINECONE_READ_NAMESPACE` | Namespace/alias for **queries** (e.g. `live`) |
| `PINECONE_ALIAS_NAME` | Stable alias (e.g. `live`) for blue-green swap |
| `PINECONE_SWAP_ALIAS_AFTER_INGEST` | `1` to PATCH alias after successful ingest |
| `RAG_SERVICE_SECRET` | Bearer token for `POST /query` — **must match Iframe** |

Active backend: check `VECTOR_STORE`. With **`pinecone`**, local demo uses cloud vectors; Chroma folder is unused until you switch to `chroma` and ingest.

## `Iframe/.env`

Read by: **`dev_server.py`** (local BFF only).

| Variable | Purpose |
|----------|---------|
| `RAG_API_URL` | Upstream RAG, usually `http://127.0.0.1:8000` |
| `RAG_SERVICE_SECRET` | Same value as `documentation-helper/.env` |
| `EMBED_QUERY_TIMEOUT_SECONDS` | BFF + browser wait; use **45** or higher |

Do **not** put Gemini/Tavily/Pinecone/`VECTOR_STORE` here — the RAG process never reads this file.

## Setup helpers

```bash
./scripts/init-local-env.sh   # create .env from examples if missing
./scripts/verify-setup.sh
```

After any `.env` change:

```bash
./scripts/start-demo.sh --kill
./scripts/start-demo.sh
```

Hard-refresh the browser on `/demo/` after timeout changes.

## More

- Pitfalls: [../TROUBLESHOOTING.md](../TROUBLESHOOTING.md)
- Clone / submodules: [../SETUP.md](../SETUP.md)
- Recrawl: `documentation-helper/TAVILY_RECRAWL.md`