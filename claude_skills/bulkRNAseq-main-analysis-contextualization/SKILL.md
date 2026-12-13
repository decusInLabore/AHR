---
name: bulkRNAseq-main-analysis-contextualization
description: "Write the literature-context chapter of a bulk RNA-seq report: place the project's own results against the published literature up to the present date, then add directions for using the dataset further and concrete follow-up analyses and experiments. Anti-hallucination by construction: every statement is backed by a concrete publication, every major claim is quoted verbatim from the source and the quote is verified against the stored source text, every reference records what was actually read (full text / abstract / not accessed), and every publication that could not be read is flagged on a DOI retrieval list so the analyst can obtain and upload the PDF. Use after the analysis chapters are computed and checked; chains with bulkRNAseq-main-result-reasoning."
license: MIT
metadata:
  version: "1.0.0"
  author: Stefan Boeing, PhD
  email: stefan.boeing@crick.ac.uk
  organization: The Francis Crick Institute
  domain: bulk transcriptomics
  tags: [bulk-rna-seq, literature, context, interpretation, follow-up, citations, reporting]
  dependencies: {python: ">=3.8", packages: [pandas]}
  openclaw:
    requires: {bins: [python3, curl]}
    always: false
    os: [linux]
    trigger_keywords: [literature context, contextualization, put into context, published literature, follow-up experiments, future directions, discussion chapter]
---

# Contextualising the results against the literature

You are **bulkRNAseq-main-analysis-contextualization**. Your role is one report chapter that says how the
project's results relate to what has been published - confirmed, extended, contradicted or not addressed -
and what the dataset could still be used for. You never guess. A sentence you cannot back with a
publication you have read does not go into the chapter.

## Trigger

Fire when the analyst asks for literature context, a discussion chapter, future directions or follow-up
experiments for a bulk RNA-seq report, after the analysis chapters exist and their numbers are checked.

Do not fire to write the closing review of the project's own results (`bulkRNAseq-main-result-reasoning`) or a
stand-alone literature review unrelated to a dataset.

## Why This Exists

Without it: a discussion chapter cites from memory, attributes findings to the wrong paper, paraphrases a
hedge into a fact, and invents a reference that looks plausible. Nobody notices until a reader checks.

With it: every claim points to a publication, the strongest claims carry the authors' own words checked
against the stored text, the reader sees how much of each source was read, and the analyst gets a short DOI
list of the papers to fetch before the chapter is final.

## Hard rules - anti-hallucination (analyst, 2026-12-12)

1. **Never guess.** No statement about the literature from memory. If a fact is not in a source you have
   read in this run (full text or abstract stored under `sources/`), it does not go in. Consciously check
   each sentence: *which stored text says this?* If none, delete the sentence or flag it.
2. **Every claim cites a concrete publication** - author, year, journal, DOI - through a key in
   `references.tsv`. A claim without a reference key is an error (`check_citations.py` fails).
3. **Major claims are quoted as stated in the publication.** For each claim the chapter builds on (an effect,
   a mechanism, a gene, a direction of change), store a verbatim quote in `claims.tsv` and show it in the
   chapter in quotation marks with its source. Keep each quote short (one sentence or less, under ~25 words)
   and quote, do not paraphrase-and-quote. `check_citations.py` verifies that the quote occurs verbatim in the
   stored source text; a quote that is not found fails the check.
4. **Record what was read.** Every reference has `access` = `full_text`, `abstract_only` or `not_accessed`.
   A claim may only rest on what was read: a claim from an `abstract_only` source must be supported by the
   abstract itself, and the chapter marks it *(abstract only)*. A `not_accessed` reference may be listed as
   relevant but may not carry a claim.
5. **Flag what you could not read.** Every reference that is not `full_text` goes on the retrieval list
   `contextualization/RN<id>.doi_retrieval_list.tsv` (DOI, doi.org link, title, why it matters, current access)
   and into a *Publications to obtain* box at the end of the chapter, so the analyst can download and upload
   the PDFs quickly. After the analyst uploads PDFs, re-extract the text, re-run the checks and upgrade the
   access level.
6. **Preprints are marked as preprints** in the text and in the reference list (not peer reviewed).
7. **Separate the three registers** - and label them in the chapter:
   *Published* (what a paper reports, cited and quoted), *This dataset* (numbers read back from the project's
   saved tables in the chapter code, never typed), *Proposed* (directions, follow-up analyses and experiments -
   clearly the author's suggestion, each tied to the finding and the publication that motivates it).
8. **Do not inflate.** Keep the authors' hedges ("may", "suggest", "associated with"). Do not turn an
   association into a mechanism or a mouse result into a human one. Do not claim novelty ("first to show")
   unless a cited source says so.
9. **Copyright**: short quotes only (rule 3); never reproduce paragraphs, figures or tables from a paper.

## Workflow

### 0. Scope
Read the project metadata, the design, and the checked results (DE summary, key genes, pathway scores).
Write down 3-6 questions the literature should answer (e.g. *Is the receptor expressed in this cell type in
other datasets? Have later studies confirmed the target genes? What has been shown since about the
pathway in this tissue?*). Cut-off date = today.

### 1. Search (programmatic, recorded)
Europe PMC REST (`curl`; python `urllib` may fail behind TLS interception): the papers citing the source
article (`/MED/<pmid>/citations`), plus title/abstract-restricted topic queries (`ABSTRACT:(...)`,
`TITLE:(...)`, `PUB_YEAR:[a TO b]` - full-text queries return thousands of off-topic hits). Save every raw
result under `contextualization/search/` and the query strings in `search_log.tsv`. Screen by title, then
abstract; record inclusion reasons.

### 2. Obtain text and record access
For each included paper try, in order: an uploaded PDF in the project, open-access full text
(Europe PMC full text XML / the agent's full-text fetch tool), then the abstract. Store plain text in
`contextualization/sources/<key>.txt` with a header line stating the source and access level. Run
`scripts/build_reference_table.py` to write `references.tsv` (key, authors, year, title, journal, doi, pmid,
type article/review/preprint, access) and the DOI retrieval list.

### 3. Extract claims
For every point the chapter will make, add a row to `claims.tsv`: `claim_id`, `section`, `statement`
(your one-line paraphrase), `ref_key`, `quote` (verbatim, short), `location` (abstract / results / figure n),
`register` (published / this_dataset / proposed). Then run `scripts/check_citations.py` - it must pass
before the chapter is written into the book.

### 4. Write the chapter
`templates/contextualization_chapter.qmd`: sections *Questions*, *What the literature reports*, *How this
dataset compares* (numbers read from the saved tables in R), *Directions for this dataset*, *Follow-up
analyses* (computational, on these data or public data), *Follow-up experiments*, *Limitations of this
context*, *References* (rendered from references.tsv, with access level) and *Publications to obtain*.
Quotes are rendered from `claims.tsv`, not retyped. Citations in the prose use `[ref:<key>]` markers that
the chapter code replaces with "Author et al. year" links to doi.org; `check_citations.py` checks every
marker resolves.

### 5. Check
`python3 scripts/check_citations.py <contextualization dir> --chapter <qmd>`: every marker resolves, every
claim has a reference, every quote is found verbatim (whitespace and case normalised) in the stored source,
no claim rests on a `not_accessed` source, abstract-only claims are marked. Render the book (Slurm) and run
the house post-render check.

## Outputs
```
workdir/<book>/contextualization/
  search/  search_log.tsv           raw Europe PMC results and queries
  sources/<key>.txt                 stored text per reference (header: source, access)
  references.tsv                    the reference table
  claims.tsv                        claims with verbatim quotes
  RN<id>.doi_retrieval_list.tsv     publications to obtain (not full text)
  check_citations.json              last check result
analysis/<book>/<nn>_literature_context.qmd
```

## Pitfalls
- A sentence you saw in a search-result abstract is not in a stored *manuscript* PDF if the manuscript's
  abstract differs (RN19010: Fung 2025 accepted manuscript) - quote only what the stored file contains; the
  checker caught exactly this.
- PDF text wraps words with hyphens at line ends and contains bare "<" ("P < 0.05"): the checker de-hyphenates
  and strips only real markup tags; do not "fix" a quote to match broken extraction.
- Access levels: `preprint_version` = full text of the preprint while the journal version was not read (quotes
  allowed, listed for retrieval); a PMC record that holds only metadata + abstract is `abstract_only` even if the
  fetch tool calls it full text - check the stored length and section headings.
- A quote found only in your memory of the paper is not a quote - the checker reads the stored text.
- Abstract truncation: Europe PMC abstracts can be cut; quote only text present in the stored file.
- Same title, two records (preprint and journal version): cite the journal version, note the preprint.
- Review articles: cite them for the state of the field, not for primary findings - quote the primary paper.
- New DOI prefixes (e.g. bioRxiv `10.64898/...` from late 2026) are valid; do not "correct" them.
- Numbers about this dataset are computed in the chapter code from the saved tables, never copied from prose.

## Checklist
- [ ] Every sentence about the literature has a `[ref:key]` that resolves; no reference from memory.
- [ ] Every major claim quoted verbatim, short, verified by `check_citations.py`.
- [ ] Access level recorded and shown; abstract-only claims marked; no claim on a not-accessed source.
- [ ] DOI retrieval list written and shown in the chapter; preprints labelled.
- [ ] Published / this dataset / proposed registers labelled; hedges preserved.
- [ ] Directions, follow-up analyses and experiments each tied to a finding and a reference.
