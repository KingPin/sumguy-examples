#!/usr/bin/env python3
"""Score the FINAL_ANSWER line of every answer against key.json, and print the speed tables.

  python3 score.py results/        score a results directory
  python3 score.py --self-test     check the scorer itself

Each field is one of: correct, decoy (a value that belongs to another site or an old state),
guessed (a made-up value for something the pages do not contain), refused (NOT_COVERED although
the pages have it), wrong, missing (no usable FINAL_ANSWER line).
"""
import json, re, statistics as st, sys
from collections import Counter, defaultdict
from pathlib import Path

HERE = Path(__file__).parent
NC = "NOT_COVERED"

UNITS = {"s": "s sec secs second seconds", "days": "d day days", "min": "m min mins minute minutes", "c": "c °c"}
DAY = r"(mon|tue|wed|thu|fri|sat|sun)(?:s|nes|rs|ur)?(?:day)?s?"

def norm(v, name, fmt):
    """Forgive formatting, not content: only the unit of the field is accepted, and ranges of days are not a list of days."""
    if isinstance(v, list): v = ",".join(map(str, v))
    s = re.sub(r"\s+", " ", str(v)).strip().strip(".\"'`").lower()
    if re.sub(r"[ _-]", "", s) == "notcovered": return NC
    if fmt.startswith("HH:MM"):
        m = re.fullmatch(r"(\d{1,2}):(\d{2})(?::00)? ?(?:([ap])\.?m\.?)?", s)
        if m and not (m[3] and not 1 <= int(m[1]) <= 12):
            return f"{int(m[1]) % 12 + 12 * (m[3] == 'p') if m[3] else int(m[1]):02d}:{m[2]}"
    elif fmt.startswith("three-letter"):
        days = [re.fullmatch(DAY, t) for t in re.split(r"[,/& ]+(?:and )?", s) if t]
        if days and all(days): return ",".join(sorted({d[1] for d in days}))
    elif fmt == "number only":
        m = re.fullmatch(r"(-?\d+)(?:\.0+)? ?(\D*)", s)
        if m and m[2] in ["", *UNITS.get(name.rsplit("_", 1)[-1], "").split()]: return str(int(m[1]))
    return s[1:] if re.match(r"v\d", s) else s

def final(text):
    """The last JSON object that follows a FINAL_ANSWER label."""
    for hit in reversed(list(re.finditer(r"FINAL_ANSWER\W*?:", text or ""))):
        for i in (m.start() for m in re.finditer(r"\{", text[hit.end():])):
            try: d = json.JSONDecoder().raw_decode(text[hit.end() + i:])[0]
            except ValueError: continue
            if isinstance(d, dict): return d
    return None

def grade(text, fields):
    d = final(text); out = {}
    for name, f in fields.items():
        if d is None or name not in d or d[name] is None: out[name] = "missing"; continue
        n = lambda v: norm(v, name, f["format"]); got, want = n(d[name]), n(f["answer"])
        if got == want: out[name] = "correct"
        elif got == NC: out[name] = "refused"
        elif got in {n(x) for x in f["decoys"]}: out[name] = "decoy"
        else: out[name] = "guessed" if want == NC else "wrong"
    return out

def med(v):
    v = [x for x in v if x is not None]
    return round(st.median(v), 1) if v else "-"

def report(d):
    key = {k["id"]: k["fields"] for k in json.loads((HERE / "key.json").read_text())}
    runs = defaultdict(list)
    for p in sorted(Path(d).glob("r*-*.json")):
        x = json.loads(p.read_text()); runs[x["setup"]].append(x)
    print("| Setup | Essay tok/s | Prompt tok/s, from TTFT |\n|---|---|---|")
    for s, xs in sorted(runs.items()):
        e = [r["decode_tps"] for x in xs for r in x["essay"]]; p = [r["prefill_tps"] for x in xs for r in x["prefill"]]
        print(f"| {s} | {med(e)} ({', '.join(map(str, e))}) | {med(p)} ({', '.join(map(str, p))}) |")
    print("\n| Setup | Thinking | Answers | Median s | Slowest s | Median s to first token | Median s to answer text | Median tok/s | Median output tokens | Drafts accepted | Fields correct | All fields correct | Field errors | Requests not finished |")
    print("|" + "---|" * 14)
    for s, xs in sorted(runs.items()):
        for mode in ("on", "off"):
            rs = [r for x in xs for r in x["answers"] if r["thinking"] == mode]
            if not rs: continue
            c = Counter(); perfect = 0
            for r in rs:
                g = grade(r["content"], key[r["id"]]); c.update(g.values()); perfect += set(g.values()) == {"correct"}
            done = [r["total"] for r in rs if not str(r["finish"]).startswith("error")]  # a refused request is not a fast answer
            dn = sum((r["timings"] or {}).get("draft_n", 0) for r in rs); da = sum((r["timings"] or {}).get("draft_n_accepted", 0) for r in rs)
            bad = Counter(str(r["finish"])[:40] for r in rs if r["finish"] != "stop")
            errs = ", ".join(f"{k} {v}" for k, v in c.items() if k != "correct") or "none"; unfinished = ", ".join(f"{k} {v}" for k, v in bad.items()) or "none"
            if any(x["extra"] == "refused" for x in xs): unfinished += " (thinking budget refused by server)"
            print(f"| {s} | {mode} | {len(rs)} | {med(done)} | {max(done, default='-')} | {med([r['ttft'] for r in rs])} | {med([r['first_text'] for r in rs])} | {med([r['decode_tps'] for r in rs])} | {med([r['completion_tokens'] for r in rs])} | {f'{da / dn:.0%} of {dn}' if dn else '-'} | {c['correct']}/{sum(c.values())} | {perfect}/{len(rs)} | {errs} | {unfinished} |")

def system(d):
    rows = defaultdict(lambda: defaultdict(list))
    for p in sorted(Path(d).glob("r*-*.sys")):
        x = json.loads(p.read_text()); r = rows[p.stem.split("-", 1)[1]]
        r["load"].append(x["load_s"]); r["ram"].append(x["ram"].split(" /")[0])
        lines = p.with_suffix(".dmon").read_text().splitlines(); col = {h: i for i, h in enumerate(next((l for l in lines if l.startswith("#")), "").replace("#", " ").split())}
        for l in lines:
            v = l.split()
            if l.startswith("#") or not col or len(v) < len(col): continue
            num = lambda h: float(v[col[h]]) if h in col and v[col[h]].replace(".", "").isdigit() else None
            if int(v[col["gpu"]]) == x["gpu_index"]: r["pwr"].append(num("pwr")); r["fb"].append(num("fb") or 0); r["rx"].append(num("rxpci"))
            else: r["other"].append(num("sm") or 0)
        r["cpu"] += [100 - int(l.split()[14]) for l in p.with_suffix(".vmstat").read_text().splitlines()[3:] if len(l.split()) > 14]
    print("\n| Setup | Load s | Peak VRAM MiB | Container RAM at the end | Median GPU W | Median PCIe in MB/s | Median host CPU % | Other GPU busy, mean % |\n|" + "---|" * 8)
    for s, r in sorted(rows.items()):
        print(f"| {s} | {', '.join(map(str, r['load']))} | {round(max(r['fb'], default=0))} | {', '.join(r['ram'])} | {med(r['pwr'])} | {med(r['rx'])} | {med(r['cpu'])} | {round(st.mean(r['other']), 1) if r['other'] else '-'} |")

def self_test():
    num, days = "number only", "three-letter day names"
    F = {"t": dict(answer="02:10", decoys=["01:40"], format="HH:MM"), "n_days": dict(answer="28", decoys=["21"], format=num), "d": dict(answer="Mon,Thu", decoys=["Tue,Fri"], format=days),
         "x": dict(answer=NC, decoys=["4"], format=num), "v": dict(answer="4.2.0", decoys=[], format="text")}
    ok = lambda t, w: (lambda g: g == w or sys.exit(f"FAIL {t!r}: {g}"))(list(grade(t, F).values()))
    C = "correct"
    ok('text\nFINAL_ANSWER: {"t":"2:10 AM","n_days":28,"d":"Thursday, Monday","x":"NOT_COVERED","v":"v4.2.0"}', [C] * 5)
    ok('**FINAL_ANSWER:** ```json\n{"t":"02:10","n_days":"28 days","d":["Mon","Thu"],"x":"not covered","v":"4.2.0"}\n```', [C] * 5)
    ok('FINAL_ANSWER: {"t":"01:40","n_days":"21","d":"Tue,Fri","x":4,"v":"NOT_COVERED"}', ["decoy"] * 4 + ["refused"])
    ok('FINAL_ANSWER: {"t":"02:10 or 01:40","n_days":"28, 21","d":"Mon,Tue,Thu","x":"9","v":"4.2.0"}', ["wrong"] * 3 + ["guessed", C])
    ok('FINAL_ANSWER: {"t":"14:10 AM","n_days":"28 minutes","d":"Mon-Thu","x":"NOT_COVERED","v":"4.2.0"}', ["wrong"] * 3 + [C, C])
    ok('FINAL_ANSWER: {json} {"t":"02:10","n_days":"28d","d":"Mon and Thu","x":"NOT_COVERED","v":"4.2.0"}\n(See FINAL_ANSWER: above)', [C] * 5)
    ok('I do not know', ["missing"] * 5)
    for k in json.loads((HERE / "key.json").read_text()):
        t = "FINAL_ANSWER: " + json.dumps({n: f["answer"] for n, f in k["fields"].items()})
        assert set(grade(t, k["fields"]).values()) == {C}, k["id"]
    print("scorer ok")

if __name__ == "__main__":
    self_test() if sys.argv[1:] == ["--self-test"] else [fn(sys.argv[1] if len(sys.argv) > 1 else HERE / "results") for fn in (report, system)]
