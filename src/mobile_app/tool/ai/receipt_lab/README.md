# Offline receipt research tools

Reusable source selected from P01 replay, P02A diagnostics/instrumentation and P02B
annotation. This directory is tooling, outside the app composition. It does not
change HD05, OCR, parser rules or the existing `../evaluate_receipts.dart` text
benchmark. No network service or model is required.

Keep captures, images, annotations, identity sidecars, generated views, profiles
and reports in a **new ignored directory under the repository's `tmp/`**. Never
write into a frozen research run. Only the invented fixtures under `tests/fixtures`
are distributable here; their numbers and labels are not experimental results.

Requirements: existing Dart package resolution for the mobile app, Python 3.9+
(stdlib), Node 18+ for annotation validation; browser tests need Node 22+ and a
local Chrome/Edge executable. Do not install or update dependencies merely to
open an Inspector. Use the repository's resolved package config and lockfile.

## Geometry replay

From `src/mobile_app`, with `$out` pointing to a new directory under the root `tmp/`:

```powershell
dart --packages=.dart_tool/package_config.json tool/ai/receipt_lab/replay_geometry.dart $captures assets/config/category_keywords.json "$out/replay.json" $sourceRevision
```

Arguments are capture JSON, classifier JSON, **new output file**, source revision.
The capture envelope is `cases: [{id, before, after?}]`; each populated variant
has `success`, `text`, `lines`, `ocr_ms` and `geometry` (ML Kit ordered
blocks/lines/elements). This reuses saved geometry and runs the current
`LayoutReceiptParser`; it does not invoke native OCR. Before/after remain separate.
Result serialization includes row bands and original `(block,line,element)` source
IDs. Never renumber source tokens in a downstream candidate adapter. Supply the
actual revision and record dirty-source and input hashes separately when relevant.
The command refuses to overwrite output. Capture failures set a nonzero exit code.
Replay duration is not Android end-to-end latency.

## Instrumentation overlay

From the repository root:

```powershell
python src/mobile_app/tool/ai/receipt_lab/instrument.py --mobile-root src/mobile_app --package-config src/mobile_app/.dart_tool/package_config.json --output "$out/overlay"
dart --packages="$out/overlay/package_config.json" "$out/overlay/replay_trace.dart" $captures src/mobile_app/assets/config/category_keywords.json "$out/trace-on.json" $sourceRevision on
dart --packages="$out/overlay/package_config.json" "$out/overlay/replay_trace.dart" $captures src/mobile_app/assets/config/category_keywords.json "$out/trace-off.json" $sourceRevision off
```

The recipe targets parser source at `675c750` (P02A's baseline): 47 exact-anchor,
mechanically reversible replacements in three files. It copies `lib/` into an
isolated **local output**, rewrites only that overlay and a separate package
config, and produces a patch and transform ledger. No full overlay belongs in
Git. A missing source anchor fails; discard an incomplete output and use a fresh
directory after inspecting the mismatch. Do not weaken anchors to force success.
Verify complete result parity between on/off and the baseline before using trace.
Events describe executed branches; skipped hypothesis scores are not reconstructed.
The null sink disables trace in the overlay; product source has no sink added.

## Diagnostic Inspector

Provide an image-map JSON whose keys are `id/before` or `id/after`, with paths
relative to that JSON. Then, from the repository root:

```powershell
python src/mobile_app/tool/ai/receipt_lab/build_view.py diagnostic --captures $captures --replay "$out/trace-on.json" --images $imageMap --output "$out/diagnostic"
```

The builder checks original token identity/text, hashes supplied images, and
creates HTML/JS with **local data** only in the new output. Open `index.html`
directly, or serve the repository over loopback with `python -m http.server 8879
--bind 127.0.0.1`. Source images and output must be on the same drive and within
the served tree for HTTP. Images must be upright in the exact saved geometry
frame; decoded dimensions are checked in the browser. Hashing alone does not
establish image provenance or verify EXIF orientation.

OCR levels, bands, row evidence, field/review details and actual trace events are
selectable. Union boxes and arrows are display aids. An empty trace means no
events supplied, not proof that a branch did not execute. No labels or accuracy
are inferred by this viewer.

## Annotation Inspector and validation

```powershell
node src/mobile_app/tool/ai/receipt_lab/annotation/validate.cjs $annotations $identitySeed
python src/mobile_app/tool/ai/receipt_lab/build_view.py annotation --annotations $annotations --output "$out/annotation"
```

Image paths resolve from the annotation file's directory; use `--image-base` if
the frozen file was moved. The seed is copied byte-for-byte. UI image URLs are a
separate generated map, preserving image identities in exports. Image hashes
must match. The optional validator identity seed locks corpus membership, image
hash/path/size and exposure; without it validation checks structure and review
claims, not provenance authenticity.

Schema retains `exma.annotation/1.0.0` field/review/provenance semantics. Only the
old fixed 30-receipt count and 01–30 IDs are generalized: a nonempty corpus of
nonempty IDs is accepted; imports must still exactly cover the supplied seed.
The exposure model remains `exposed_review_pool`, with no independent-holdout
claim. `schema_check.js` implements only the keywords used by this schema.

Edits revoke receipt/field verification; explicit human review requires reviewer
name and image/field attestation. Review records are claims, not authenticated
signatures. Visible values, absent, unreadable and unassessed stay distinct; no
default quantity or inferred money is inserted. Arithmetic warnings never repair
labels. Seed provenance remains history even after later human approval.

Autosave uses corpus, page path and browser origin. File/HTTP and separate
profiles have separate storage. Export JSON frequently; keep exports local,
versioned and separate from frozen inputs. No OCR/parser output is loaded by the
annotation view. Do not treat an AI draft or pseudo-label as human ground truth.

## Checks

```powershell
node src/mobile_app/tool/ai/receipt_lab/tests/test_annotation.cjs
python -m unittest discover -s src/mobile_app/tool/ai/receipt_lab/tests -p 'test_*.py' -v
node src/mobile_app/tool/ai/receipt_lab/tests/test_browser.cjs --chrome $browserExecutable --output "$out/browser-check" --diagnostic $diagnosticUrl --annotation $annotationUrl
```

Browser checks use a new local profile, report console/load/external requests,
test overlays/trace, annotation review invalidation and import/export, and save
screenshots under the specified ignored output. They must never target a
reviewer's active annotation browser profile. The SVG and JSON fixtures are
invented, with an explicit synthetic provenance; generate replay into `tmp/`
using `tests/fixtures/captures.synthetic.json` and supply its image map to the
diagnostic builder.

## Frozen evaluation framework and P03 evidence adapter

From the repository root, with all data paths pointing to local files:

```powershell
python src/mobile_app/tool/ai/receipt_lab/evaluation/evaluator.py --labels $approvedLabels --anchors $fixedAnchors --predictions $replay --manifest $manifestCsv --output "$out/evaluation.json"
python -m unittest discover -s src/mobile_app/tool/ai/receipt_lab/evaluation -p 'test_*.py' -v
python src/mobile_app/tool/ai/receipt_lab/build_view.py evaluation --captures $captures --replay $replay --images $imageMap --annotations $approvedLabels --anchors $fixedAnchors --evaluation "$out/evaluation.json" --output "$out/evaluation-view"
```

The evaluator is the reviewed P02C implementation, unchanged. Do not use Python
`-O`: the original CLI uses an assertion to refuse existing outputs. Its 19
synthetic tests preserve matching, normalization and denominator behavior. Extra
tests cover the adapter and view join. CLI stdout includes reference diagnostics;
redirect logs only into ignored local outputs. Do not commit generated JSON or JS.

The Evaluation Inspector reuses diagnostics/trace and adds GT ↔ prediction,
FN/FP, field states, matching evidence, metadata and aggregate metrics. It shows
the supplied result; it does not recompute scores or verify review authenticity.
Run-specific causal notes and manual adjudication details are omitted; retain
the original local audit alongside the generated view. Use browser checks with
`--evaluation $evaluationUrl` for this mode.

P03 candidates can directly emit P01-compatible replay (`cases[].result`, with
item-aligned `rows[].bands` and `layout.bands[].tokens`), or add
`cases[].item_source_ids`, a list per output item of original source triples:

```json
{"item_source_ids": [[[0, 0, 0], [0, 0, 1]], [[0, 1, 0]]]}
```

This example is invented and represents two output items. Pass that envelope to:

```powershell
python src/mobile_app/tool/ai/receipt_lab/evaluation/evidence_adapter.py --predictions $candidateExport --captures $captures --output "$out/candidate-replay.json"
```

The adapter copies item values/order, resolves original source IDs and bounds
from saved geometry, and creates one serialization band per item. Those bands
are **not** parser decisions or reconstructed grouping. No labels/anchors are
accepted. Empty/unknown/malformed evidence is rejected; duplicate predictions
may share source evidence and remain subject to one-to-one matching. Preserve
line/block fallback IDs; never relabel source identity based on field agreement.
Use a direct debug export when the candidate already supplies native bands/traces.

Keep the reviewed threshold (0.50), anchors, scopes, normalization and denominators
fixed for comparisons. Missing originals must fail; parser exceptions retain FN.
Run candidates only when P03 is separately assigned. See the
[protocol](../../../../../docs/git_history/template3/receipt_evaluation_protocol.md)
and [baseline analysis](../../../../../docs/git_history/template3/receipt_baseline_analysis.md)
for scoring, uncertainty and limits. Research labels and identity anchors stay
outside the runtime parser and app assets.
