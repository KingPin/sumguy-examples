#!/usr/bin/env python3
"""Send the essay, long-prompt and wiki tests to one OpenAI-compatible server. Saves after every answer."""
import argparse, http.client, json, os, time, urllib.error, urllib.request
from pathlib import Path

ap = argparse.ArgumentParser(description=__doc__)
ap.add_argument("--url", required=True); ap.add_argument("--model", default="test")
ap.add_argument("--setup", required=True); ap.add_argument("--round", type=int, default=1); ap.add_argument("--out", required=True)
ap.add_argument("--sampling", choices=("qwen", "gemma"), required=True)
ap.add_argument("--modes", default="on,off", help="thinking modes for the wiki questions; empty string skips them")
ap.add_argument("--essays", type=int, default=1); ap.add_argument("--prefills", type=int, default=1)
ap.add_argument("--extra", default="{}", help="extra JSON request fields for thinking-on requests")
a = ap.parse_args()
extra = json.loads(a.extra)
P = json.loads((Path(__file__).parent / "prompts.json").read_text())

def sampling(think):
    if a.sampling == "gemma": return {"temperature": 0.2}
    return {"temperature": 1.0, "top_p": 0.95, "top_k": 20} if think else {"temperature": 0.7, "top_p": 0.8, "top_k": 20, "presence_penalty": 1.5}

def run(messages, max_tokens, think):
    body = {"model": a.model, "messages": messages, "max_tokens": max_tokens, "stream": True, "stream_options": {"include_usage": True}, **sampling(think)}
    body |= extra if think else {"chat_template_kwargs": {"enable_thinking": False}}
    req = urllib.request.Request(a.url + "/v1/chat/completions", json.dumps(body).encode(), {"Content-Type": "application/json"})
    t0 = time.monotonic(); first = first_text = last = finish = None; usage = timings = None; reasoning, content = [], []
    with urllib.request.urlopen(req, timeout=900) as r:
        for raw in r:
            line = raw.decode().strip()
            if not line.startswith("data: ") or line == "data: [DONE]": continue
            c = json.loads(line[6:]); usage = c.get("usage") or usage; timings = c.get("timings") or timings
            for ch in c.get("choices") or []:
                d = ch.get("delta") or {}; think_part = d.get("reasoning_content") or d.get("reasoning"); text = d.get("content"); now = time.monotonic()
                if think_part or text: first = first or now; last = now
                if think_part: reasoning.append(think_part)
                if text: content.append(text); first_text = first_text or now
                finish = ch.get("finish_reason") or finish
    t1 = time.monotonic(); u = usage or {}; n = u.get("completion_tokens"); p = u.get("prompt_tokens")
    since = lambda t: round(t - t0, 2) if t else None
    return {"ttft": since(first), "first_text": since(first_text), "total": since(t1), "prompt_tokens": p, "completion_tokens": n,
            "decode_tps": round((n - 1) / (last - first), 1) if n and n > 1 and last and last > first else None,
            "prefill_tps": round(p / (first - t0)) if p and first and first > t0 else None,
            "finish": finish, "timings": timings, "reasoning": "".join(reasoning), "content": "".join(content)}

def safe(*args):
    t0 = time.monotonic()
    try: return run(*args)
    except (OSError, ValueError, http.client.HTTPException) as e:  # keep going: one failed request is a result, not a reason to stop
        return dict.fromkeys(("ttft", "first_text", "prompt_tokens", "completion_tokens", "decode_tps", "prefill_tps", "timings")) | {"total": round(time.monotonic() - t0, 2), "finish": f"error: {e}", "reasoning": "", "content": ""}

def tag(messages, name):
    """Unique first line, so that no engine can reuse a cached prompt."""
    m = [dict(x) for x in messages]; m[0]["content"] = f"[{a.setup} round {a.round} {name}]\n" + m[0]["content"]; return m

essay = lambda i: tag([{"role": "user", "content": "Write a detailed 700-word essay on the history of lighthouses."}], f"essay {i}")
res = {"setup": a.setup, "round": a.round, "sampling": a.sampling, "extra": extra, "essay": [], "prefill": [], "answers": []}
def save():  # write beside, then swap, so an interrupted run never leaves half a file
    Path(a.out + ".tmp").write_text(json.dumps(res, indent=1) + "\n"); os.replace(a.out + ".tmp", a.out)

safe(essay("warmup"), 200, False)  # discarded
if extra:
    try: run([{"role": "user", "content": "What is 17*23?"}], 600, True)
    except urllib.error.HTTPError as e: print("extra fields refused, dropped:", e.code, flush=True); extra = {}; res["extra"] = "refused"
    except (OSError, ValueError, http.client.HTTPException) as e: print("thinking warmup failed:", e, flush=True)
for i in range(a.essays): res["essay"].append(safe(essay(i), 600, False)); save()
longest = max(P, key=lambda p: len(p["messages"][1]["content"]))
for i in range(a.prefills): res["prefill"].append(safe(tag(longest["messages"], f"prefill {i}"), 16, False)); save()
print(a.setup, "essay", [r["decode_tps"] for r in res["essay"]], "prefill", [r["prefill_tps"] for r in res["prefill"]], flush=True)
for mode in filter(None, a.modes.split(",")):
    for p in P:
        r = safe(tag(p["messages"], f"{p['id']} {mode}"), 8192, mode == "on"); res["answers"].append({"id": p["id"], "thinking": mode, **r}); save()
        print(a.setup, mode, p["id"], r["total"], "s", r["completion_tokens"], "tok", r["decode_tps"], "tok/s", r["finish"], flush=True)
