#!/usr/bin/env python3
"""web_deploy.py - publish a rendered bulk RNA-seq report to the bioLOGIC web folder
(skill bulkRNAseq-main-build-biologic-website). Standard library only.

    python web_deploy.py --settings design/<id>.analysis.settings.json --src html_local/<book> [--dry-run]

Rules of the bioLOGIC web folder (<web_folder> = .../bioLOGIC_external/data/<id>/html, served as
<site>/mdata/<id>/html/):
  * every TOP-LEVEL .html becomes a navigation tab named after the file - so only the pages listed in
    biologic.website.tabs are published as .html; any other top-level .html is published as .htm (links rewritten);
  * index.html redirect stubs, site_libs/ and search.json are not published;
  * if the settings record names a code repository (reproducibility.git_repo_url), the GitHub button page
    GitHub_Repo.html is written - a minimal meta-refresh redirect to the repository, the same form as
    <site>/mdata/<id>/html/GitHub_Repo.html of an earlier published project. Being a top-level .html it becomes the "GitHub_Repo" tab
    button of the site (house default; analyst 2026-12-12). The name can be overridden with
    biologic.website.github_tab.file;
  * an existing web folder is never overwritten: it is renamed to html_bak_<stamp> first;
  * folders 2775, files 664 (the web server user reads them).
Several books (main report + analysis modules, e.g. a coverage book) share one web folder: publish each with its
own --src. Every publish records its files in the marker (per-source manifest); a publish that would overwrite a
file belonging to ANOTHER source is refused (rename the module's figure / table / page bases instead). The tab
page of a module must be listed in biologic.website.tabs, and the Report text must get the module's intro
paragraph (biologic_operational.R::bl_report_modules, STEP=report_modules) - a new tab without it is incomplete.
"""
import argparse, json, os, re, shutil, sys, time
from pathlib import Path

SKIP = {"index.html", "search.json"}
SKIP_DIRS = {"site_libs", ".quarto"}
GITHUB_TAB = "GitHub_Repo.html"            # default name of the GitHub button page (house example)
MARKER = ".biologic_web_deploy"   # written into a folder this script created; a re-publish updates it in place


def github_page(url):
    """The GitHub button page: exactly the minimal redirect of the house example
    (<site>/mdata/<id>/html/GitHub_Repo.html of an earlier published project). No body, no styling - the bioLOGIC
    site renders the tab button from the file name, and the page only forwards to the repository."""
    return '<html>\n<head>\n<meta http-equiv="refresh" content="0; url=%s" />\n</head>\n</html>\n' % url


def github_tab_name(settings):
    w = settings.get("biologic", {}).get("website", {})
    return ((w.get("github_tab") or {}).get("file")) or GITHUB_TAB


def plan(settings, src):
    w = settings["biologic"]["website"]
    tabs = list(w["tabs"])
    repo = (settings.get("reproducibility") or {}).get("git_repo_url", "")
    gh = github_tab_name(settings)
    tabs = [t for t in tabs if t not in ("GitHub_Analysis_Repo.html",) or t == gh]   # old house name
    if repo and repo != "ASK" and gh not in tabs:
        tabs.append(gh)                              # default: a repo exists -> GitHub button, last tab
    rename = {}
    for p in sorted(src.glob("*.html")):
        if p.name in SKIP or p.name in tabs:
            continue
        rename[p.name] = p.with_suffix(".htm").name  # not a tab -> .htm
    # index.html is a redirect stub (not published): links to it point to the page it redirects to
    stub = src / "index.html"
    if stub.exists():
        m = re.search(r"url=['\"]?([^\"'>\s]+)", stub.read_text(errors="replace"), re.I)   # Quarto writes URL='x.html'
        tgt = m.group(1) if m else tabs[0]
        rename["./index.html"] = rename.get(tgt, tgt); rename["index.html"] = rename.get(tgt, tgt)
    return w, tabs, repo, rename


def publish(settings_path, src, dry_run=False):
    settings = json.load(open(settings_path)); src = Path(src)
    w, tabs, repo, rename = plan(settings, src)
    web = Path(w["web_folder"])
    log = {"web_folder": str(web), "tabs": tabs, "renamed": rename, "github": repo}
    if dry_run:
        print(json.dumps(log, indent=1)); return log
    marker = {}
    if web.exists() and any(web.iterdir()) and not (web / MARKER).exists():
        bak = web.with_name("html_bak_" + time.strftime("%Y%m%d%H%M"))
        web.rename(bak); log["backup"] = str(bak)
    elif (web / MARKER).exists():
        log["updated_in_place"] = True
        marker = json.load(open(web / MARKER))
    web.mkdir(parents=True, exist_ok=True)
    # per-source manifests; an old single-source marker owns every file already in the folder
    sources = marker.get("sources") or ({marker["src"]: [str(q.relative_to(web)) for q in web.rglob("*") if q.is_file() and q.name != MARKER]}
                                        if marker.get("src") else {})
    mine = []
    for q in src.rglob("*"):
        if not q.is_file() or q.name in SKIP or set(q.relative_to(src).parts) & SKIP_DIRS:
            continue
        rel = q.relative_to(src)
        if len(rel.parts) == 1:
            nm = rename.get(q.name, q.name)
            if q.suffix == ".html" and nm.endswith(".html") and q.name not in tabs:
                continue
            rel = Path(nm)
        mine.append(str(rel))
    foreign = {f: o for o, fl in sources.items() if o != str(src) for f in fl}
    clash = sorted(f for f in mine if f in foreign and f != github_tab_name(settings))
    if clash:
        sys.exit("refused: these files of %s would overwrite files of another published book: %s" % (src, clash[:20]))
    sources[str(src)] = mine
    log["sources"] = {k: len(v) for k, v in sources.items()}
    keys = sorted(rename, key=len, reverse=True)       # "./index.html" before "index.html"
    pat = re.compile('(?<=["\'/])(' + "|".join(re.escape(k.lstrip("./")) for k in keys) + ')(?=["\'#?])') if rename else None
    flat = {k.lstrip("./"): v for k, v in rename.items()}
    books = sorted({Path(s).name for s in sources} - {src.name})
    xbook = re.compile(r'(?<=["\'])\.\./(?:%s)/([^"\'#?]+)' % "|".join(re.escape(b) for b in books)) if books else None
    for p in src.iterdir():
        if p.name in SKIP or p.name in SKIP_DIRS:
            continue
        if p.is_dir():
            shutil.copytree(p, web / p.name, dirs_exist_ok=True); continue
        name = rename.get(p.name, p.name)
        if p.suffix == ".html" and name.endswith(".html") and p.name not in tabs:
            continue
        if p.suffix in (".html", ".htm"):
            t = p.read_text(errors="replace")
            if pat:
                t = pat.sub(lambda m: flat[m.group(0)], t)
            # Links between books: locally a module book reaches the main book as ../<book>/<page>; on the web
            # every book shares one flat folder, so the ../<book>/ prefix is dropped for any book that is (or is
            # being) published here.
            t = xbook.sub(lambda m: m.group(1), t) if xbook else t
            (web / name).write_text(t)
        else:
            shutil.copy2(p, web / name)
    gh = github_tab_name(settings)
    if repo and gh in tabs:
        (web / gh).write_text(github_page(repo))
    (web / MARKER).write_text(json.dumps({"date": time.strftime("%Y-%m-%dT%H:%M:%S"), "src": str(src), "sources": sources}))
    for root, dirs, files in os.walk(web):
        os.chmod(root, 0o2775)
        for f in files:
            os.chmod(os.path.join(root, f), 0o664)
    log["verify"] = verify(web, tabs, repo=repo if (repo and repo != "ASK") else "", gh=github_tab_name(settings))
    json.dump(log, open(Path(settings_path).parent.parent.parent.parent / "workdir" / "02_biologic_website" / "web_deploy.json", "w"), indent=1)
    print(json.dumps(log, indent=1))
    return log


def verify(web, tabs, repo="", gh=GITHUB_TAB):
    web = Path(web)
    github = None
    if repo:
        p = web / gh
        txt = p.read_text(errors="replace") if p.exists() else ""
        m = re.search(r'http-equiv="refresh"\s+content="0;\s*url=([^"]+)"', txt)
        github = {"file": gh, "exists": p.exists(), "target": m.group(1) if m else None,
                  "ok": bool(m) and m.group(1) == repo}
    top_html = sorted(p.name for p in web.glob("*.html"))
    nested_html = [str(p.relative_to(web)) for p in web.rglob("*.html") if p.parent != web]
    broken, warnings = [], []
    for p in list(web.glob("*.htm")) + list(web.glob("*.html")):
        t = re.sub(r"<script\b.*?</script>", "", p.read_text(errors="replace"), flags=re.S | re.I)
        for h in re.findall(r'<(?:a|img|link|iframe|source|embed)\b[^>]*?\b(?:href|src)="([^"#?]+)', t):
            if re.match(r"^(https?:|mailto:|data:|javascript:|//)", h):
                continue
            if re.match(r"^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+/", h) and not (web / h).exists():
                warnings.append(f"{p.name} -> {h} (external link without scheme)"); continue
            if not (web / h).exists():
                broken.append(f"{p.name} -> {h}")
    return {"top_level_html": top_html, "tabs_ok": top_html == sorted(tabs),
            "nested_html": nested_html, "broken_relative_links": broken[:50], "n_broken": len(broken), "warnings": warnings[:20],
            "github_button": github}


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--settings", required=True); ap.add_argument("--src", required=True)
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    r = publish(a.settings, a.src, a.dry_run)
    v = r["verify"]
    gh_ok = v.get("github_button") is None or v["github_button"]["ok"]
    sys.exit(0 if a.dry_run or (v["tabs_ok"] and not v["n_broken"] and not v["nested_html"] and gh_ok) else 1)
