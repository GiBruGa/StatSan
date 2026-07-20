# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

PointSan Desktop is a single-file curation/analysis tool for the national public-toilet dataset ("cartographie nationale : densité, installations, terrain"). It's the collaborator-only companion to the field-survey PWA "PointSan Mobile" — Mobile lets anyone report/confirm toilets from the ground; Desktop is where a small number of trusted collaborators reconcile official datasets (Gouv/OSM exports), curate the map, and publish the authoritative base to the shared Supabase backend. No build step, no package.json, no test suite — the whole app is one HTML file.

## Files

- `PointSan_v5.0.html` — the current version. Bump the filename (and `APP_VERSION`) together on future releases; don't leave a stale-named file with newer content, and don't leave the old-named file behind once superseded (`git mv`, don't copy).
- The file is intentionally large (~9MB): it embeds three copies of the app's map data / logic:
  1. `<!--MAPDATA--><script>const MAP_DATA = {...}` — the embedded seed dataset (`MAP_DATA.toi`/`.jeux`/`.sites`/`.aires`/`.epci`).
  2. `<!--APPSRC--><script>const APP_JS_SOURCE = "...";</script><!--/APPSRC-->` — the entire app JS, JSON-escaped into one string constant. This is what `buildExportHtml()` re-embeds (verbatim) when a collaborator exports a standalone HTML snapshot.
  3. `<!--APPRUN--><script>...</script><!--/APPRUN-->` — the same JS, unescaped and actually executed on page load.

**Gotcha for edits**: (1) and (2)/(3) must always be byte-identical (module 2 is just `JSON.stringify()` of module 3's source). When editing the app logic, edit a detached working copy of the JS (extract the `APPRUN` block to its own `.js` file, edit that, then re-inject both `APPSRC` and `APPRUN` from it) rather than hand-editing the 9MB HTML file directly — after re-injecting, verify with a quick script that `JSON.parse(appsrc_string) === apprun_raw_js`. Never redeclare `MAP_DATA` itself when regenerating the seed block (`<!--MAPDATA-->`) — mutate `MAP_DATA.toi = [...]` etc., since classic `<script>` tags on one page share a single `let`/`const` scope and a redeclaration throws a silent, page-breaking `SyntaxError` (see PointSan Mobile's CLAUDE.md for the full story on this).

## Running / testing locally

No dev server needed — open the HTML file directly (`file://`) or serve the directory. There's no lint/test/build command: verify changes by loading the page in a browser and exercising the flow you changed. Login is required for anything but the welcome screen (collaborator email+password against Supabase Auth); use the `execute_sql` MCP tool to inspect/clean up test writes rather than trusting the UI alone, and prefer creating a disposable test collaborator (insert into `auth.users` + `public."Collaborators"`, delete both afterward) over testing against a real collaborator's account.

## Architecture

**Data model**: `MAP_DATA.toi` is a flat array of objects mirroring the shared `SanitaryBlocks_Inventory` table row-for-row (`UB_id`, `Sources`, `Name`, `Adresse`, `City`, `District`, `Region`, `Provider`, `Latitude`, `Longitude`, `Exists`, `MSB`/`PMR`/`Urinals`/`Showers`/`ChangingRooms`, `Automatic`, `Verified`/`Certified`, `Rating_*`, `Comment`, `Equipment`, five `Photo_*` fields). `classify(t)` (`'v'|'g'|'o'|'c'`) is the single accessor used everywhere instead of reaching into `Sources`/`Verified`/`Certified` directly. `MAP_DATA.jeux`/`.sites`/`.aires` stay **positional 6-field arrays** (`[nom, ville, dep, reg, lat, lon]`) — deliberately *not* migrated to objects, since they're simple/flat and object-ifying them would have doubled the size of this rewrite for no behavioural benefit. `MAP_DATA.epci` is local-only (see below) and untouched by any server sync.

**Publish / pull ("Bases cartographiques — serveur partagé")**: `btn-publish-base` upserts `MAP_DATA.toi` into `SanitaryBlocks_Inventory` (batched POST, `Prefer: resolution=merge-duplicates`, conflicts on the `UB_id` primary key) and replaces `POI_Inventory` per `Category` code (`jeux→CP`, `sites→TS`, `aires→SA`; delete-by-category then insert, so the three categories never clobber each other or any future category). `btn-pull-base` does the reverse, paginating both tables. **EPCI density is not part of this sync** — `epci_base` no longer exists server-side; the layer is still importable locally via CSV (see below) pending a real analysis view over the `Studies`/`Study_Entities`/`Provider_Targeting` star schema (out of scope for the current app code, tracked separately).

**Collaborator auth**: Supabase email/password auth gates the whole app (welcome screen aside) and every write to `SanitaryBlocks_Inventory`/`POI_Inventory` server-side via RLS (`exists (select 1 from "Collaborators" where email = auth.jwt()->>'email')`). Mobile's anonymous writes go through separate `SECURITY DEFINER` RPCs instead — Desktop never touches those RPCs, it has direct table access.

**Per-toilet editing** (`openAnnotate`/`btn-annotate-save`): a modal that edits a `MAP_DATA.toi` object's fields directly (name/address/city/district/region/provider/automatic/counts/exists/position/comment) — no separate annotation-overlay object, no JSON export/import step. Field edits are purely local until the next "Publier toutes les bases". Photos and star ratings are read-only here (`photoGalleryHtml`/`ratingSummaryHtml`) — those are populated by PointSan Mobile field reports, not edited from Desktop.

**CSV reconciliation** ("Mettre à jour les données", `btn-open-update`): imports a raw Overpass/data.gouv.fr export and diffs it against the current data, entirely client-side (Papa.parse). Three flavours:
- `toi` (OSM refresh) / `jeux`/`sites`/`aires`: generic new-vs-gone diff (`renderGenericDiff`/`applyUpdate`) using a spatial grid (`buildGrid`/`findNearest`/`haversine`) — these geo helpers are index-parameter-agnostic (work with either numeric array indices or string object-property names for `latIdx`/`lonIdx`), which is what let the `toi` branch move to objects without rewriting them.
- `toi_gouv` (official government export): `renderGouvPreview`/`applyGouvUpdate` reconciles against the OSM-sourced subset of `MAP_DATA.toi`, upgrading matches to `Sources:['Gouv','OSM']` (Vérifiée), filling only *empty* fields from the official row (never overwriting a value already on the object), demoting previously-matched points that no longer appear, and adding genuinely new Gouv-only points. A point is never silently resurrected/dropped if it's within threshold of an existing point with `Exists === false` (`wasDeletedNearby`) — since there's no longer a separate "confirmedTerrain" flag distinct from `Exists`, the rule leans conservative: don't drop a point just because one import happened to miss it, only when something has positively marked it gone.
- `epci`: full local replacement, no server round-trip.

## Conventions specific to this codebase

- French throughout: UI strings, code comments where present, domain terms. Match this for new user-facing text.
- No framework, no bundler — one global script, `innerHTML` string-building for all dynamic UI (modals, popups, panel sections). Re-attach `addEventListener` calls every time you rebuild a chunk of `innerHTML`, right next to the markup that creates the elements — this file's existing functions all follow that pattern.
- `CHANGELOG`/`APP_VERSION` at the top of the script are user-visible (the "À propos" panel) — bump both and add an entry for any user-facing change, and keep the `<title>` tag and filename in sync with `APP_VERSION`.
- When editing the JS, prefer the `Edit` tool with exact literal matches over scripted (e.g. Python) bulk string substitution — a regex-escape-in-a-triple-quoted-string mistake here silently corrupts working JS (wrong number of backslashes, unescaped newlines inside string literals) in a way that's easy to miss until the page fails to parse.
