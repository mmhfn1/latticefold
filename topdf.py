"""Turns the plan's markdown into a printable A4 HTML page, then a PDF via Edge.

Usage:  python topdf.py <in.md> <out.pdf>      with no arguments it runs its own checks.
Only the markdown this plan uses is supported: headings, tables, fenced code, lists, bold, inline code, links.
"""
import html as H
import os
import re
import subprocess
import sys

CSS = """@page { size: A4; margin: 18mm 16mm 16mm 16mm; }
html { font-size: 10.5pt; }
body { font-family: "Segoe UI", Calibri, system-ui, sans-serif; color: #15171a; line-height: 1.5; margin: 0; }
h1 { font-size: 1.8rem; line-height: 1.22; margin: 0 0 .9rem; padding-bottom: .7rem; border-bottom: 2px solid #15171a; letter-spacing: -.01em; }
h2 { font-size: 1.16rem; margin: 1.6rem 0 .5rem; padding-top: .5rem; border-top: 1px solid #c9ced6; break-after: avoid; }
h3 { font-size: .99rem; margin: 1.1rem 0 .3rem; color: #0b3a66; break-after: avoid; }
h2 + h3 { margin-top: .45rem; }
p { margin: .48rem 0; orphans: 2; widows: 2; }
ul, ol { margin: .42rem 0; padding-left: 1.2rem; }
li { margin: .26rem 0; orphans: 2; widows: 2; }
strong { color: #000; }
code { font-family: "Cascadia Mono", Consolas, monospace; font-size: .87em; background: #eef1f5; padding: .08em .3em; border-radius: 3px; }
pre { background: #f5f7fa; border-left: 3px solid #0b3a66; padding: .65rem .8rem; margin: .65rem 0; font-size: .8rem; line-height: 1.45; white-space: pre; break-inside: avoid; }
pre code { background: none; padding: 0; font-size: 1em; }
table { border-collapse: collapse; width: 100%; margin: .7rem 0; font-size: .86rem; break-inside: avoid; }
th, td { border: 1px solid #c9ced6; padding: .28rem .45rem; text-align: left; vertical-align: top; }
th { background: #eef1f5; font-weight: 600; }
hr { border: none; border-top: 1px solid #c9ced6; margin: 1.3rem 0; }
a { color: #0b3a66; }
"""

INLINE = (
    (re.compile(r"`([^`]+)`"), lambda m: "<code>" + H.escape(m[1]) + "</code>"),
    (re.compile(r"\*\*([^*]+)\*\*"), lambda m: "<strong>" + m[1] + "</strong>"),
    (re.compile(r"\*([^*\n]+)\*"), lambda m: "<em>" + m[1] + "</em>"),
    (re.compile(r"\[([^\]]+)\]\(([^)]+)\)"), lambda m: f'<a href="{m[2]}">{m[1]}</a>'),  # already escaped by the outer pass
)


def inline(text):
    """Escape, then apply inline markup. Code spans are escaped twice over, so unescape inside them."""
    out = H.escape(text)
    for pattern, repl in INLINE:
        out = pattern.sub(repl, out)
    return re.sub(r"<code>(.*?)</code>", lambda m: "<code>" + H.unescape(m[1]) + "</code>", out, flags=re.S)


def row(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


def convert(md):
    lines = md.split("\n")
    out, i, title = [], 0, ""
    while i < len(lines):
        line = lines[i]
        if line.startswith("```"):  # fenced code
            i += 1
            body = []
            while i < len(lines) and not lines[i].startswith("```"):
                body.append(lines[i])
                i += 1
            out.append("<pre><code>" + H.escape("\n".join(body)) + "</code></pre>")
        elif re.match(r"^\s*\|.*\|\s*$", line) and i + 1 < len(lines) and re.match(r"^\s*\|[\s:|-]+\|\s*$", lines[i + 1]):
            head = row(line)
            i += 2
            cells = []
            while i < len(lines) and re.match(r"^\s*\|.*\|\s*$", lines[i]):
                cells.append(row(lines[i]))
                i += 1
            i -= 1
            body = "".join("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>" for r in cells)
            out.append("<table><tr>" + "".join(f"<th>{inline(c)}</th>" for c in head) + "</tr>" + body + "</table>")
        elif re.match(r"^#{1,3} ", line):
            n = len(line) - len(line.lstrip("#"))
            text = inline(line[n + 1:])
            if n == 1 and not title:
                title = re.sub(r"<[^>]+>", "", text)
            out.append(f"<h{n}>{text}</h{n}>")
        elif re.match(r"^\s*([-*]|\d+\.) ", line):
            ordered = bool(re.match(r"^\s*\d+\. ", line))
            tag = "ol" if ordered else "ul"
            items = []
            while i < len(lines) and re.match(r"^\s*([-*]|\d+\.) ", lines[i]):
                items.append(inline(re.sub(r"^\s*([-*]|\d+\.) ", "", lines[i])))
                i += 1
            i -= 1
            out.append(f"<{tag}>" + "".join(f"<li>{t}</li>" for t in items) + f"</{tag}>")
        elif re.match(r"^---+\s*$", line):
            out.append("<hr>")
        elif line.strip():
            para = [line]
            while i + 1 < len(lines) and lines[i + 1].strip() and not re.match(r"^(#{1,3} |```|---+\s*$|\s*([-*]|\d+\.) |\s*\|)", lines[i + 1]):
                i += 1
                para.append(lines[i])
            out.append("<p>" + inline(" ".join(para)) + "</p>")
        i += 1
    return (f"<!DOCTYPE html>\n<html lang=\"en\"><head><meta charset=\"utf-8\"><title>{H.escape(title)}</title>\n"
            f"<style>{CSS}</style></head><body>\n" + "\n".join(out) + "\n</body></html>\n")


def topdf(md_path, pdf_path):
    edge = next((p for p in (r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
                             r"C:\Program Files\Microsoft\Edge\Application\msedge.exe") if os.path.exists(p)), None)
    if not edge:
        raise SystemExit("Edge not found; install it or print the HTML by hand.")
    with open(md_path, encoding="utf-8") as f:
        page = convert(f.read())
    html_path = os.path.splitext(pdf_path)[0] + ".html"
    with open(html_path, "w", encoding="utf-8") as f:
        f.write(page)
    subprocess.run([edge, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                    f"--print-to-pdf={os.path.abspath(pdf_path)}", "file:///" + os.path.abspath(html_path).replace("\\", "/")],
                   check=True, capture_output=True, timeout=180)
    return pdf_path


def check():
    got = convert("# T\n\nA **bold** and `x<y` and [L](http://a?b=1&c).\n\n| a | b |\n|---|---|\n| 1 | 2 |\n\n- one\n- two\n\n1. first\n\n```\nv < 2 & t\n```\n\n---\n")
    for want in ("<title>T</title>", "<strong>bold</strong>", "<code>x&lt;y</code>", 'href="http://a?b=1&amp;c"', ">L</a>",
                 "<th>a</th>", "<td>2</td>", "<ul><li>one</li><li>two</li></ul>", "<ol><li>first</li></ol>",
                 "<pre><code>v &lt; 2 &amp; t</code></pre>", "<hr>"):
        assert want in got, (want, got)
    assert "<p></p>" not in got
    print("checks pass")


if __name__ == "__main__":
    check() if len(sys.argv) < 3 else print(topdf(sys.argv[1], sys.argv[2]))
