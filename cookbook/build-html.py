#!/usr/bin/env python3
"""Build cookbook.html from the Markdown pages in this folder. Run it after editing a page."""
import html
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
KINDS = {"Read-only check": "check", "Change": "change", "Rollback": "rollback", "Test": "test", "Setup": "setup"}
CSS = """:root{--bg:#111315;--panel:#1a1d21;--line:#2c3138;--text:#e6e8eb;--muted:#9aa3ad;--link:#7cb7ff;
--check:#3fb27f;--change:#e3a33b;--test:#a97ff0;--rollback:#ef6a6a;--setup:#8a96a3}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);
font:16px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Inter,sans-serif}
main{max-width:1000px;margin:0 auto;padding:32px 16px 120px}h1{font-size:30px;line-height:1.2}
h1.page{margin-top:72px;padding-top:24px;border-top:3px solid var(--line)}
h2{margin-top:40px;padding-top:12px;border-top:1px solid var(--line)}h3{margin:28px 0 0;font-size:17px}
a{color:var(--link)}code{font:13.5px/1.5 ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;background:#22262b;padding:1px 5px;border-radius:4px}
.cmd{margin:10px 0 12px;border:1px solid var(--line);border-left:5px solid var(--setup);border-radius:8px;background:var(--panel);overflow:hidden}
.cmdhead{display:flex;justify-content:space-between;align-items:center;gap:12px;padding:8px 10px;border-bottom:1px solid var(--line);background:#1f2328}
.chips{display:flex;flex-wrap:wrap;gap:6px}.chip{font-size:12.5px;font-weight:600;padding:2px 8px;border-radius:999px;background:#2a2f36}
.chip:first-child{background:#2f3a48;color:#cfe3ff}
.copy{font:600 13px sans-serif;color:var(--text);background:#2d333b;border:1px solid #444c56;border-radius:6px;padding:5px 12px;cursor:pointer}
.copy:hover{background:#373e47}.copy.done{background:var(--check);color:#08130d}
pre{margin:0;padding:12px 14px;overflow-x:auto}pre code{background:none;padding:0;white-space:pre}
.note{color:var(--muted)}.legend span{display:inline-block;margin-right:14px;font-size:14px}
.legend i{display:inline-block;width:10px;height:10px;border-radius:2px;margin-right:5px}
nav{columns:2;column-gap:32px}nav a{display:block;padding:3px 0}@media(max-width:600px){nav{columns:1}}
""" + "".join(f".cmd.{k}{{border-left-color:var(--{k})}}.cmd.{k} .chip:last-child{{color:var(--{k})}}\n" for k in KINDS.values())
JS = """document.querySelectorAll('.copy').forEach(b=>b.addEventListener('click',async()=>{
const t=b.closest('.cmd').querySelector('code').textContent+'\\n';let ok=true;
try{await navigator.clipboard.writeText(t)}catch(e){const a=document.createElement('textarea');a.value=t;
document.body.appendChild(a);a.select();ok=document.execCommand('copy');a.remove()}
b.textContent=ok?'Copied':'Copy failed';b.classList.add('done');
setTimeout(()=>{b.textContent='Copy';b.classList.remove('done')},1500)}));"""


def inline(text):
    parts = re.split(r"(`[^`]+`)", text)
    out = []
    for p in parts:
        if len(p) > 2 and p.startswith("`"):
            out.append(f"<code>{html.escape(p[1:-1])}</code>")
            continue
        p = html.escape(p, quote=False)
        p = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", p)
        p = re.sub(r"\[([^\]]+)\]\(([a-z0-9-]+)\.md\)", r'<a href="#\2">\1</a>', p)
        out.append(re.sub(r"\[([^\]]+)\]\((https?://[^)]+)\)", r'<a href="\2">\1</a>', p))
    return "".join(out)


def page(path):
    out, label, code = [], None, None
    title = path.stem
    for line in path.read_text(encoding="utf-8").splitlines():
        if code is not None:
            if line == "```":
                kind, *where = label
                chips = "".join(f'<span class="chip">{html.escape(c)}</span>' for c in [*where, kind])
                body = html.escape("\n".join(code))
                out.append(f'<div class="cmd {KINDS[kind]}"><div class="cmdhead"><div class="chips">{chips}</div>'
                           f'<button class="copy" type="button">Copy</button></div><pre><code>{body}</code></pre></div>')
                code = None
            else:
                code.append(line)
        elif line.startswith("```"):
            code = []
        elif m := re.match(r"^\S+ \*\*(.+?)\*\* · (.+)$", line):
            label = [m[1], *m[2].split(" · ")]
        elif line.startswith("# "):
            title = line[2:]
            out.append(f'<h1 class="page" id="{path.stem}">{inline(title)}</h1>')
        elif m := re.match(r"^(##+) (.+)$", line):
            out.append(f"<h{len(m[1])}>{inline(m[2])}</h{len(m[1])}>")
        elif line.startswith("> "):
            out.append(f'<p class="note">{inline(line[2:])}</p>')
        elif line.startswith("_Status"):
            out.append(f'<p class="note">{inline(line.strip("_"))}</p>')
        elif line and line != "---" and not line.startswith("[All pages]"):
            out.append(f"<p>{inline(line)}</p>")
    return title, "\n".join(out)


def main():
    order = re.findall(r"\]\(([a-z0-9-]+)\.md\)", (HERE / "README.md").read_text(encoding="utf-8"))
    pages = [(slug, *page(HERE / f"{slug}.md")) for slug in order]
    nav = "".join(f'<a href="#{s}">{html.escape(t)}</a>' for s, t, _ in pages)
    legend = "".join(f'<span><i style="background:var(--{v})"></i>{k}</span>' for k, v in KINDS.items())
    doc = (f'<!DOCTYPE html>\n<html lang="en"><head><meta charset="utf-8">'
           f'<meta name="viewport" content="width=device-width, initial-scale=1"><title>IT cookbook</title>'
           f"<style>{CSS}</style></head><body><main><p class=\"legend\">{legend}</p><h1>IT cookbook</h1>"
           f"<p>Find the task, copy the command. Press Ctrl+F (Cmd+F on a Mac) to search every page. "
           f"Names, IDs and addresses are examples: swap in your own.</p><nav>{nav}</nav>"
           + "\n".join(b for _, _, b in pages) + f"</main><script>{JS}</script></body></html>\n")
    (HERE / "cookbook.html").write_text(doc, encoding="utf-8")
    print(f"cookbook.html: {len(pages)} pages, {doc.count('class=' + chr(34) + 'cmd ')} cards")


if __name__ == "__main__":
    main()
