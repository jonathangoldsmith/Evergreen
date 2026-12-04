"""Set up and check the database (never prints the URL):
  creates the tables, loads the web snapshot for a persona, reads it back, runs one recommendation
  through the logger and reads the audit record back.
PYTHONPATH=. uv run python scripts/db_check.py [persona]"""
import sys
from harness import store
from harness.web import research

persona = sys.argv[1] if len(sys.argv) > 1 else "jordan"
if not store.enabled():
    sys.exit("DATABASE_URL is not set in harness/.env (vercel env pull, or Neon's connection string)")
snap = research.load_snapshot(persona)
if not snap:
    sys.exit(f"no snapshot for {persona}; run scripts/prefetch_web.py {persona} first")
print("save:", store.save_candidates(snap))
rows = store.load_candidates(persona)
print("read back:", len(rows or []), "candidates")
rid = store.log_recommendation(persona, "check", "test", 0, {"check": True})
print("audit write:", rid)
print("audit read:", bool(rid and store.get_recommendation(rid)))
print("recent:", [(r["item"], r["source"]) for r in store.recent_recommendations(persona, 3)])
