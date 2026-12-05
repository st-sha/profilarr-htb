# Maintaining the HTB database in Profilarr v2

A guide for someone who knows Profilarr v1 well and hasn't used v2 yet. It explains how each
version works, maps v1 ideas to v2, and gives step-by-step routines for keeping this database
up to date.

Each routine has a status:

- **Verified on 2.2.0**: done for real against this database in Profilarr v2.2.0.
- **From the 2.2.0 source**: written from Profilarr's code and docs, not yet clicked through.

Paths like `/databases/<id>/changes` are pages in the v2 web UI (port 6869 on the server).

## 1. How each version works

### v1

- The database is a folder of YAML files in git: `regex_patterns/`, `custom_formats/`,
  `profiles/` and `media_management/`.
- v1 clones the repo into its `db/` folder. You edit files (by hand or in the v1 UI), commit and
  push to `stable`.
- Pressing Pull in v1 does two things at once: it pulls the repo, and it pushes the profiles and
  custom formats to Radarr and Sonarr.
- HTB changes were marked with `CUSTOM:` comments. Upstream changes came in as git merges.
- v1 never managed naming, quality definitions or delay profiles.

### v2

- The database is a list of SQL change files ("ops") in `ops/`, numbered `0`, `1`, `2` and so
  on. Nothing in git looks like a profile any more. A profile is whatever the ops add up to.
- Every op runs on top of a shared schema
  ([Dictionarry-Hub/schema](https://github.com/Dictionarry-Hub/schema), version pinned in
  `pcd.json`). The schema defines the tables and seeds the qualities and languages.
- v2 replays all ops, in number order, into an in-memory database (the "cache"). The UI reads and
  edits that cache.
- When you edit something in the UI, v2 writes a new op. Where that op goes depends on whether
  the database has a GitHub token (section 3). With a token, it becomes a **draft** that you can
  export to git. Without one, it stays inside v2 as a local change.
- **Export** (on the database's Changes page) bundles the drafts you select into one new file,
  `ops/<next number>.<your message>.sql`. It commits that file with your git author name and
  pushes it to the `v2` branch, using the token saved on the database.
- Pulling the database and syncing an Arr are separate actions:
  - Pulling (Updates or Changes page) fetches new commits from GitHub and rebuilds the cache.
  - Syncing is set up per Arr instance on `/arr/<id>/sync`. You choose which profiles, naming,
    media settings, quality definitions and delay profile that Arr gets. Each section has a
    trigger: Manual, On Pull or Schedule.
- **Drift** (`/arr/<id>/drift`) compares what v2 would sync with what the Arr has now. It never
  writes to the Arr.

## 2. Concept map

| v1 | v2 |
| --- | --- |
| `regex_patterns/*.yml` | Regular Expressions |
| `custom_formats/*.yml` | Custom Formats, each with conditions |
| `profiles/*.yml` | Quality Profiles: General, Qualities and Scoring tabs |
| Quality group with a negative id | A group inside the profile's Qualities tab. Groups belong to one profile |
| `custom_formats_radarr` / `custom_formats_sonarr` | A score row with arr type Radarr or Sonarr instead of All |
| `language: must_original` | Profile language Any, plus the "Not Original" custom format scored -1 in every profile (op 2) |
| `media_management/naming.yml` | Media Management, Naming config `default` (Radarr and Sonarr) |
| `media_management/misc.yml` | Media Management, Media Settings config `default` |
| `media_management/quality_definitions.yml` | Media Management, Quality Definitions config `default` |
| (not managed) | Delay Profiles: `HTB Default` |
| Custom format tests in YAML | Not converted. v2 has its own Testing tab on each custom format |
| `CUSTOM:` comments | The op file name and the commit message |
| Edit YAML, push, Pull in v1 | Add an op (in git, or exported from the UI), Pull in v2, then Sync (after cutover) |
| `git merge upstream/stable` | Read upstream's new ops and copy the changes you want (routine 4.5) |

## 3. Layers, and how a change reaches git

Every compile replays four layers in order:

1. **Schema**: the shared tables and seed data.
2. **Base**: the ops in this repo, then any drafts not yet exported.
3. **Tweaks**: optional SQL files in the repo's `tweaks/` folder (unused here).
4. **User**: local changes kept only inside that v2 install.

The repo is public, so v2 links and pulls HTB without a token. Steven chose on 2026-10-18 not to
keep a long-lived GitHub token in v2. That leaves two ways to publish a change:

**Path A: write the op in git (no token).** Verified on 2.2.0 (op 5, the delay profile).

1. In a Copilot session in a `profilarr-htb` worktree, or by hand, add
   `ops/<next number>.<short-name>.sql` with the SQL change. Copy the style of the existing ops,
   and check it with the offline harness if the session has it.
2. Commit as `st-sha <st-sha@users.noreply.github.com>` and push to `v2` from this PC. The GitHub
   login already on the PC is enough. GitHub rejects pushes of commits that carry Steven's private
   email address (error GH007).
3. In v2, open Databases, then HTB, then Changes, and click **Pull N commits**.

**Path B: edit in the v2 UI with a short-lived token.** From the 2.2.0 source, not yet exercised.

1. At GitHub, create a fine-grained token: owner `st-sha`, only `st-sha/profilarr-htb`, Contents
   read and write, expiring tomorrow.
2. In v2, open Databases, then HTB, then Settings. Paste the token. When the Git Author fields
   appear, set them to Steven Shaw / st-sha@users.noreply.github.com (GitHub refuses the private
   address). Keep Local Ops Only **Disabled**, then save.
3. Make the edits. With a token saved and local ops off, each edit is a base **draft**.
4. Export the drafts (4.6) the same day.
5. Revoke the token at GitHub, or let it expire. v2 can't clear a stored token, but an expired one
   is useless. Pulls keep working, because the clone on the server was made without a token.

Without a token, UI edits on HTB become local user ops. They change what v2 would sync, but they
never reach git. Don't edit HTB in the UI unless you're following Path B.

Never turn on Local ops for HTB. Edits would then stay inside v2 even with a token.

The HTB database's link settings in v2:

| Setting | Value |
| --- | --- |
| Name | HTB |
| Repository | `https://github.com/st-sha/profilarr-htb`, branch `v2` (fixed at link time) |
| Personal access token | None. Only a 1-day token during a Path B session |
| Local ops | Off |
| Sync strategy | Every hour (checks for new commits only) |
| Auto pull | Off. Pull by hand |
| Conflict strategy | Ask |
| Git author | Steven Shaw, st-sha@users.noreply.github.com (set during Path B) |

## 4. Routines

Routines 4.1 to 4.4 describe the UI steps, which need a Path B session (section 3). On Path A,
ask a Copilot session to write the same change as a new op, then pull it in v2 (4.7).

### 4.1 Change a score

Status: from the 2.2.0 source.

1. Quality Profiles, then the HTB database, then the profile, then **Scoring**.
2. Change the score and save. The change is now a draft.
3. If the score should differ between Radarr and Sonarr, set the row's arr type rather than
   making two profiles.
4. Export it (4.6).

### 4.2 Add or move a release group in a tier

Status: from the 2.2.0 source.

Release group tiers are custom formats (for example `Remux Tier 1`), with one condition per group
that points at a regular expression.

1. If the group has no regular expression yet: Regular Expressions, then HTB, then New. Name it
   after the group and set the pattern (copy upstream's when it exists).
2. Custom Formats, then HTB, then the tier format, then **Conditions**. Add a Release Group
   condition that uses the new regular expression, not required, not negated.
3. To move a group, delete its condition from the old tier and add it to the new one in the same
   session, so both land in one export.
4. Export it.

### 4.3 Add a custom format

Status: from the 2.2.0 source.

1. Custom Formats, then HTB, then New. Give it a name, a description and tags.
2. Add conditions on the Conditions tab. Optionally add test releases on the Testing tab.
3. Score it in each profile that should use it (4.1). A format no profile scores is never synced.
4. Export it.

### 4.4 Create or change a profile

Status: from the 2.2.0 source.

- **Never rename an existing profile.** Radarr and Sonarr match profiles by name. A rename creates
  a new profile and leaves every movie, series and request default on the old one.
- The Qualities tab sets order, groups, allowed qualities and the "upgrade until" quality. Top to
  bottom is highest to lowest priority. Qualities inside one group rank equally. v2 sends a
  group's members to the Arr in reverse of the order shown, which is how the converted groups
  match live.
- To add a profile, use New on the Quality Profiles page.

### 4.5 Bring in upstream (Dictionarry) changes

Status: from the 2.2.0 source. Planned helper: a script that lists upstream ops touching only
release groups or regex.

HTB's database is not a fork of Dictionarry's v2 database, so git can't merge it. Instead:

1. Dictionarry stays linked in v2 as a reference database (auto-pull off). Open its **Updates**
   page to see new upstream commits, then pull it. That only changes Dictionarry's copy inside v2.
2. Read what changed: the op files in
   [Dictionarry-Hub/database, branch v2](https://github.com/Dictionarry-Hub/database/tree/v2/ops),
   or the same entity in the Dictionarry database inside v2.
3. Copy the changes you want into HTB by hand in the UI, usually regex patterns and tier
   membership. Review score or quality group changes against HTB's ranking model before copying.
4. Export with a message that names the upstream op, for example
   `copy upstream 131: add XYZ to 2160p Quality Tier 3`.
5. TRaSH Guides stays linked as a cross-check only.

For a large catch-up, write the op in git instead (Path A). Op 7 did this on 2026-10-19: a
three-way comparison of upstream v1 at HTB's last merge, HTB and Dictionarry v2 listed every group
change, and only tier and ban updates in formats HTB scores were copied. Removals that would unban
a group were left out. Each condition type is its own group in the Arrs' matching, so copy a
group as a `release_group` condition, even where upstream used another type.

### 4.6 Export changes to git

Status: from the 2.2.0 source. Needs a Path B session (section 3), not yet exercised.

1. Databases, then HTB, then **Changes**. "Outgoing Changes" lists every draft.
2. If "Incoming Changes" shows commits, pull them first. Export is blocked while the local copy is
   behind GitHub.
3. Tick the drafts to ship. Changes they depend on are ticked automatically (amber).
4. Type a commit message. It also becomes the op file name, so keep it short and specific.
5. Click **Preview export**, check the diff, then **Approve & Export**.
6. v2 validates the SQL against a clean build, writes `ops/<n>.<message>.sql`, commits it as the
   git author set on the database, and pushes to `v2`.

To throw a draft away instead, tick it and click **Drop selected changes** (the bin icon).

### 4.7 Pull the database after a commit made outside v2

Status: verified on 2.2.0 (ops 5 and 6, 2026-10-18).

If someone adds or fixes an op directly in git (for example in a Copilot session), v2 has to pull
it before the next export:

1. Databases, then HTB, then **Changes**. The "Incoming Changes" section shows a
   **Pull N commits** button when GitHub is ahead. The **Updates** tab lists the same commits.
2. Pull. v2 imports the new op files and rebuilds the cache.

Before cutover this is safe, because no Arr sync uses the On Pull trigger. After cutover, keep
every sync trigger on Manual, so a pull never changes an Arr by itself.

### 4.8 Run and read drift

Status: verified on 2.2.0 (parity check, 2026-10-18).

To check an Arr, it has to be connected to v2 (Arrs, then New: name, type, URL such as
`http://192.168.0.105:7878/radarr`, and its API key), with selections saved on its **Sync** page
(4.9, steps 1 to 3, Save only). Then:

1. Arrs, then the instance, then **Drift**.
2. Turn on **Detection** and click Save, then **Run Now**. It only reads from the Arr.
3. Each row is one drifted item (a profile, custom format, delay profile or media management
   config). Expand it to see the Profilarr value next to the Arr value.
4. Drift only covers what is selected on the instance's Sync page.

Known differences at the parity check (see section 7) are expected until the first sync. After
the check, the instances were deleted from v2 again, so nothing can reach the Arrs before cutover.

### 4.9 Sync to an Arr (after cutover only)

Status: selections and priority verified on 2.2.0. The Sync button itself is not yet exercised.
Cutover needs its own approval.

1. Arrs, then the instance, then **Sync**.
2. Drag the HTB database card to the top of Quality Profiles so it shows **Priority #1**.
3. Each section has its own selections and its own Trigger, Save and Sync buttons. Select only
   HTB items:
   - Media Management: HTB / default for Naming, Quality Definitions and Media Settings.
   - Delay Profiles: HTB Default.
   - Quality Profiles: Radarr's 7 HTB profiles, or Sonarr's 6.

   Save Media Management and Delay Profiles first. Quality Profiles won't save until both are set.
4. Keep Trigger on **Manual**. Click **Save** for selections, then **Sync** only when you mean to
   push. Sync and Save sit next to each other, so check which one you are pressing.
5. Run drift afterwards. It should be clean.

### 4.10 Undo a change

Status: from the 2.2.0 source.

- **Not exported yet**: drop the draft on the Changes page.
- **Already exported**: make the opposite edit in the UI and export it as a new op. Never delete
  or rewrite a published op file. Installs that already have it would go out of step with git.
- **Exported and synced**: fix the database, export, then sync again.

### 4.11 Tokens for a Path B session

Status: from the 2.2.0 source.

- HTB is linked without a token. Add one only for a Path B session (section 3), with a 1-day
  expiry, and revoke it when you're done.
- If an export fails with an auth error, the token expired or lacks access. Create a fresh 1-day
  token and paste it into HTB's Settings.
- Pulls don't use the token, so they keep working after it expires.
- The token lives only in v2's own database. Never put it in a file, a script or chat.

## 5. Safety rules

- Profile names never change.
- On every Arr's Sync page, HTB is database priority #1, above Dictionarry and TRaSH. Their
  profiles and custom formats share names with HTB's, and the highest-priority database wins.
- Every sync trigger stays Manual. Never On Pull or Schedule.
- Never turn on v2 upgrades, rename or cleanup for these Arrs. Upgrades run automated searches.
- Apply Default Delay Profile and Prompt to Sync Changes stay off in Settings, General.
- Profilarr v2 has synced production Radarr and Sonarr since the 2026-10-18 cutover. v1 is
  stopped.
- Measure a scoring re-band in a sandbox Arr before it reaches a real one.

## 6. Troubleshooting

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| Export says "Pull incoming changes first" | GitHub has commits v2 hasn't pulled | Pull on the Changes page, then export |
| Export says the repository has uncommitted changes or unpushed commits | The clone inside v2 was touched by hand | Don't edit `/config/data/databases/...` by hand. Ask for help before repairing it |
| Export fails with an auth error | No token, or the 1-day token expired | Start a Path B session with a fresh token (4.11) |
| Export says a batch failed validation | A selected draft depends on something not selected, or breaks a rule | Read the message, select the missing draft, or fix the entity |
| Database shows errors after a pull | An op failed to compile | Check Settings, Logs for "Cache failed". Fix with a new op |
| Conflicts tab has entries | Only user ops conflict. HTB's own edits are base ops | Review them. HTB should have none |
| Drift won't clear after a sync | A value the Arr rewrites (see section 7) | Compare the expanded drift row with the Arr's own UI |

## 7. What's in this branch, and known differences

Ops `0` to `3`, `5` and `6` rebuild the v1 database as live Radarr and Sonarr had it on
2026-10-18:

- `0.rosettarr.sql`: the converted v1 YAML (`stable` at `3904008`), unmodified.
- `1.htb-quality-group-member-positions.sql`: the order of qualities inside each group, which v1
  kept and the converter couldn't express.
- `2.htb-language-any-and-not-original.sql`: v1's `must_original` rule (language Any plus
  "Not Original" at -1 in every profile).
- `3.htb-streaming-services-in-rename.sql`: the 18 streaming formats that are in file names live.
- `5.htb-default-delay-profile.sql`: the "HTB Default" delay profile, matching live (prefer
  torrent, no delays, no bypass). Select it on each Arr's Sync page.
- `6.htb-unlimited-max-quality-sizes.sql`: live quality definitions have every maximum at the
  slider top (Radarr 2000, Sonarr 1000), which means unlimited. Profilarr v2 stores unlimited as
  0, so this op does too. A sync would send "no maximum", which the Arr treats the same way.

Op `4` is the first deliberate change:

- `4.htb-xvid-regex-from-dictionarry.sql`: uses Dictionarry's Xvid regex `\b(Xvid)\b` instead of
  the fork's `(?i)[-. ]Xvid`. Radarr already has it, a leftover from the June 2026 v2 trial.
  Steven chose it on 2026-10-18.

Ops `7` and `8` are changes after cutover:

- `7.htb-upstream-group-tiers-batch-1.sql`: batch 1 of the upstream group-tier review, from
  Dictionarry `fb09c84`. It adds 16 banned groups and HDT to Banned Remux, adds or moves groups
  in the Quality, Remux and WEB-DL tiers, and takes upstream's pattern fixes. That includes the
  `E` ban no longer matching E.N.D, and CtrlHD, Kitsune and SbR leaving the trusted WEBRip list.
  It leaves out upstream's ban removals and new format families. SiCFoI goes into Remux Tier 4 as
  a release-group condition, because upstream's release-title condition never matches. Steven
  approved it on 2026-10-19.
- `8.htb-framestor-encodes-tier-2.sql`: FraMeSToR's 1080p and 720p encodes move to Quality
  Tier 2, the same tier as its remuxes. Upstream ranks encoders by Golden Popcorn awards, which are
  thin for a remux group, and had put FraMeSToR at 1080p Tier 6. Steven chose this on 2026-10-19
  after a library search would have swapped FraMeSToR's lossless encodes for lossy ones. Op 19
  later moved them to decibeL's tiers.

Ops `9` to `13` are the 2026-10-19 profile review, approved by Steven on 2026-10-19 and 2026-10-20.
Each was measured on every library file and against 75 saved searches before it synced:

- `9.htb-tv-and-safety.sql`: upstream's four junk guards (Audio Description, Banned Dual Audio
  Groups, Banned Language Groups, Banned Groups (Release Title)), CAM for movies with an HTB
  "not a Blu-ray" condition, DVD Quality tiers in place of the SD tiers, 576p WEB-DL at 70,000 and
  ATV at ATVP's scores.
- `10.htb-language-and-dubs.sql`:
  - "Foreign Language Only" bans, for movies only, a release whose name carries a foreign language
    tag after the year and has no original-language audio.
  - The Balanced tiers drop to about 385,000 in the two 2160p Quality profiles, below 4K WEB-DLs
    and Tier 6 encodes.
  - `2160p Quality (English Dub)` was a Radarr profile for English-dubbed films. Op 14 removed it.
- `11.htb-audio-and-streaming.sql`: on the Quality and Remux profiles every lossless codec scores
  2,000 (DTS:X 2,010) and Atmos 400. Streaming scores become Dictionarry's, and Bravia Core gets
  +7,000 on the 4K Quality and Remux profiles.
- `12.htb-upstream-alignment.sql`:
  - Dictionarry's ban structure. Banned Groups no longer bans releases with no group, Steven's
    choice. MeGusta, PSA and iVy are unbanned. RARBG moves to Banned Groups (Regular) and
    (Efficient).
  - 39 pattern updates where HTB still had the old upstream pattern. Repack1 keeps HTB's.
  - Upstream's HDR structure: one HDR format covers HDR10, HLG and PQ, and HDR10+ stays 1,000.
  - Upscale and Extras now cover TV too.
  - Upstream formats added unscored, and Remux Only's 4K remux at 500,000.
- `13.htb-upstream-conditions.sql`: Dictionarry's condition changes on 77 formats that still had
  the v1 form. It keeps HTB's own choices (FraMeSToR at Tier 2, SiCFoI as a group, Not Original,
  CAM, the bans, the HDR family) and leaves out 1080p Efficient TV WEB Tier 5, whose season-pack
  rule couldn't be measured.
- `14.htb-remove-english-dub-profile.sql`: removes `2160p Quality (English Dub)` and the three
  formats only it scored (Resolution 1080p, Resolution 2160p, English Audio Missing). Steven chose
  on 2026-10-21 not to use a dub profile; its films went back to `2160p Quality`. Upstream's Dual
  Audio and DUBBED formats stay, unscored.
- `15.htb-hevc-like-h265.sql`: `x265 (WEB)` and `x265` now use a new regex, `x265 (Encoder)`, that
  matches only the x265 encoder tag. Before, they shared the `x265` regex, which also matches the
  word HEVC. Streaming services serve some 1080p video as untouched HEVC (often HDR10), titled
  either H.265 or HEVC. HTB has scored upstream's `h265` format at 0 since v1, so H.265 titles were
  allowed but HEVC titles were banned, and the Arrs' renamed files carry `[HEVC]`, so an allowed
  grab turned negative after import and was replaced by an H.264 copy. The shared `x265` regex is
  unchanged, so `x265 (Bluray)`, `x265 (Efficient)`, `UHD Bluray`, `Full Disc` and `HDR (Missing)`
  behave as before. Steven's choice on 2026-10-25. No scores change.
- `16.htb-untiered-4k-encoders-tier-6.sql`: BROADCAST, segment, stories and SNOW join
  `2160p Quality Tier 6`. Upstream doesn't rate them, so their 4K Blu-ray encodes had no base score
  and any 4K WEB-DL replaced them. In the library their encodes match the tiered ones (median 26 to
  42 Mbps by group, all with lossless audio), while the WEB-DLs that would replace them run about
  16 to 22 Mbps with lossy audio. Same kind of override as op 8. Steven's choice on 2026-10-25. No
  scores change. Other untiered 4K encoders stay untiered.
- `17.htb-dts-like-dolby-digital.sql`: ordinary DTS rises from 300 to 400 in all nine source
  profiles, equal to Dolby Digital. Upstream preferred DD as a proxy for newer 1080p Blu-ray
  encodes, not proven better audio fidelity
  ([rationale](https://github.com/Dictionarry-Hub/database/issues/121#issuecomment-3685036673)).
  Steven chose on 2026-11-02 not to treat the codec alone as an improvement. The update covers
  every arr type; all nine existing DTS rows use `all`, with no app-specific overrides.
  Dolby Digital, lossless audio, DTS-ES/HRA/X, other scores, profile names, thresholds and matching
  rules stay unchanged. With all other contributions tied, the Korra S03 D-Z0N3 DTS score rises
  from 404310 to 404410, tying CtrlHD DD.

  To undo op 17, append a new op (never edit op 17):

  ```sql
  UPDATE quality_profile_custom_formats
  SET score = 300
  WHERE custom_format_name = 'DTS' AND score = 400;
  ```

  This restores all nine pre-op-17 DTS rows exactly. If later ops change DTS scores, review those
  changes before using this inverse.
- `18.htb-bordure-1080p-tier-6.sql`: BORDURE joins `1080p Quality Tier 6`. Its 1080p Blu-ray
  encodes matched no tier, so any Tier 6 group outscored them by 120,000, even with lower bitrate
  and lossy audio (Curb Your Enthusiasm S11). In the library BORDURE's 512 episodes run a median
  of 12.6 Mbps and 290 carry DTS-HD MA. Same kind of override as op 16. Steven's choice on
  2026-11-02. No scores change.
- `19.htb-framestor-encodes-tier-3.sql`: FraMeSToR's 1080p and 720p encodes move from Tier 2
  (op 8) to decibeL's tiers, `1080p Quality Tier 3` and `720p Quality Tier 4`. Since op 11,
  lossless audio beats lossy from one tier below, so op 8's reason is smaller. Battlestar Galactica
  (2003) S02 showed the cost of Tier 2: FraMeSToR's pack beat decibeL's by 1,000 with no visible
  gain and without decibeL's commentary tracks. Remux Tier 2 and the unscored
  `1080p Quality Tier 6 (Efficient)` entry stay. Steven's choice on 2026-11-10. No scores change.
  It lowered 137 movie files and 191 episodes by 1,000. Keep it when copying future upstream tier
  changes.
- `20.htb-dvd-remux-just-below-dvd.sql`: "DVD Remux" goes from -999,999 to 19,700 in the eight
  profiles that banned it (`2160p Efficient` keeps 20,000). The "DVD" format every DVD encode gets
  (20,000) excludes remuxes, so the ban made a lossy DVD encode an approved replacement for an
  untouched disc remux (The Joe Schmo Show S02). At 19,700 an encode still wins a tie, and still
  wins when its audio is AAC against the remux's Dolby Digital. A remux wins only against an encode
  with no scored audio. Tiered DVD encodes always win, and full disc images stay banned. Steven's
  choice on 2026-11-10: a remux should score just a bit less than an encode.
- `21.htb-ga-web-dl-re-encode.sql`: a new format, `WEB-DL Re-encode`, matches WEB-DL releases from
  listed groups and scores -1,000 in all nine profiles, one tier step. GA is the only member: its
  Grey's Anatomy "AMZN WEB-DL" packs are x264 CRF 18 re-encodes that outscored the untouched stream
  by 920. The Arrs can't see encoder settings, so add a group only after a file comparison.
  TrollHD and RTN were reviewed and left out (some TrollHD packs are untouched streams, and Steven
  chose TrollHD for New Girl S02 and S03). Steven's choice on 2026-11-10. No library file changed.
- `22.htb-full-disc-hevc-titles.sql`: "Full Disc" requires "Not x265", which used the shared `x265`
  regex. That regex also matches the word HEVC, and every UHD disc says HEVC, so a disc set named
  "Fallout.S01.DV.HDR.2160p.BluRay.TrueHDA.7.1.HEVC-BROADCAST" (three ISOs, 284 GB) missed the ban
  and scored as a Tier 6 encode in Sonarr. Radarr already parses such titles as BR-DISK and bans
  them through "Full Disc (Quality Match)". "Not x265" now uses op 15's `x265 (Encoder)` regex, so
  only the x265 encoder tag exempts a title. Measured: no library file changed score, and 29 listings
  in the saved Sonarr previews became banned, all disc sets. Steven's choice on 2026-11-10. No
  scores change. Upstream Dictionarry has the same gap.
- `23.htb-remux-files-below-same-resolution-encodes.sql`: the Quality, Balanced and Efficient
  profiles didn't list the remux qualities, so Profilarr sent them as disallowed entries at the
  bottom of the ladder and any allowed release beat a remux file. After op 20, It's Always Sunny
  S06E13's 1080p Blu-ray remux was offered a 480i DVD remux. Remux-1080p and Remux-2160p are now
  listed, still disallowed, just below the Blu-ray encode entry of their own resolution, so an
  encode of the same resolution can still replace a remux but a lower resolution or a DVD can't.
  Measured: no score changes on either Arr; the only search decision that changes is the Sunny
  offer. Steven's choice on 2026-11-13 (option A2; A, remuxes at the top, would have stopped
  encodes replacing remuxes).
- `24.htb-theatrical-cut-labels.sql`: two changes from the movie cut and edition audit. "Theatrical"
  and "Better Theatricals" excluded any name with a Special Edition word, and "Cut" is one, so
  "Theatrical Cut" counted as unlabeled (59 of 131 theatrical-labeled saved releases). Both now use
  `Special Edition (Not Theatrical Cut)`, which skips Cut, Version or Edition right after
  "Theatrical". And "Theatrical" scores 24,500 on both Prefer Theatrical profiles, so a labeled
  theatrical beats an unlabeled release up to one encode class better. 25,000 or more would let The
  Patriot's misparsed TERMiNAL full disc replace its encode. Measured with 137 saved and fresh
  read-only searches: 34 files gain the bonus, six flagged longer cuts would get a labeled
  theatrical on a search, and six unlabeled theatrical files would move to a labeled copy of the
  same quality. Steven's choice on 2026-11-13.
- `25.htb-retire-better-theatricals.sql`: "Better Theatricals" scores 0 everywhere. It matches on
  the movie's title, and Radarr replaces that with "A Movie" before matching release titles, so it
  never applied to a release (0 of 6,348 saved). Per-movie theatrical preference is the Prefer
  Theatrical profiles. Almost Famous drops 1,000; no decision changes. Steven's choice on
  2026-11-13.
- `26.htb-upstream-batch-2-fixes-and-bans.sql`: batch 2 of the upstream review, from Dictionarry
  v2 ops 382 to 430 (head `49395e5`). Steven chose these on 2026-12-04:
  - LACTATO and TOSSATO join Banned Language Groups. MAMA and VECTOR are already banned in every
    profile, so their move between ban formats is left out.
  - Pattern fixes: Full Disc stops matching "PAL" inside words (Palm Springs, Pale Rider), German
    DL skips "WEB DL" and "WEB.DL", Atmos needs a word end ("Atmosphere" stops scoring Atmos), and
    540p counts as 576p. Plus upstream's no-behavior-change tidy of nine patterns, so later
    upstream pattern updates still apply here.
  - 2160p Efficient only: the QxR and TAoE formats (and HTB's QxR WEBs and TAoE WEBs) match member
    groups after the year or season tag and skip HONE, and XEBEC and DUSKLiGHT join
    `1080p WEB-DL HEVC Tier 1`.
  - Two differences from upstream, both measured on the library: Full Disc keeps `MPEG-2` with its
    hyphen, because upstream's `MPEG[-]?2` matches the `[MPEG2]` tag in the Arrs' file names and
    would ban 15 DVD and Raw-HD files. And the 2160p WEB-DL (Efficient) QxR and TAoE guard uses
    the Sonarr regex on Sonarr, because upstream's Radarr regex matches episode titles such as
    "Ghost in the Machines" (107 files).
  - Not taken: upstream's codec simplification (it would ban the HEVC WEB-DLs op 15 allows) and
    the Theatrical negation removal (op 24). Held for later: Blu-ray tier groups and UHD
    exceptions. The WEB-DL tiebreakers followed in op 27.
  - It adds 19 custom format tests (v2 Testing tab). No scores change. Measured read-only on
    2026-12-04: 69 Sonarr 540p WEB-DL files gain 10,000, two episodes with Atmos words in their
    titles lose 400 (no release on the indexers for either), and no file becomes banned.
- `27.htb-upstream-batch-3-web-dl-tiebreakers.sql`: upstream's WEB-DL tiebreakers (Dictionarry ops
  407, 411, 415 to 417, 423 to 425, 428). ALLEYESONME, CHORTLE, FIEND and SWEY join WEB-DL Tier 3
  (+60), HHWEB moves from Tier 3 to Tier 4 (-20), and BTN leaves WEB-DL Tier 4 (-40), because BTN
  is a tracker tag rather than a WEB-DL group. Its other tier entries stay. Amazon, Movies Anywhere,
  Netflix and iTunes Enhancement stop applying to Radarr WEBRips; the rest of upstream 423 (deleting
  three enhancement formats) is not taken. Measured read-only on 2026-12-04 and 2026-12-05: 1,933
  BTN-tagged Sonarr episodes drop 40 (many were Steven's interactive picks, such as Unsolved
  Mysteries S14 and Veronica Mars S01), 94 files gain 60 and 61 HHWEB files drop 20. Searches of
  the 14 movies and 529 episodes whose score drops found no new upgrade. Steven took it in full on
  2026-12-05, knowing those BTN packs become easier to replace later. No scores change. Seven
  custom format tests.

Known differences from live at the parity check, all accepted. v2's own drift check against
production Radarr and Sonarr confirmed them on 2026-10-18 at commit `c6b65c7`. The cutover sync
that evening applied them, and drift has been clean since:

- **Group numbering** in Radarr `2160p Remux`, `2160p Remux (Prefer Theatrical)` and
  `2160p Efficient`, and Sonarr `2160p Remux` and `2160p Efficient`. v1 numbered groups from their
  YAML ids, while v2 numbers them 1001, 1002 and so on from the top. Members, order, allowed flags
  and the cutoff group are the same, so release choice doesn't change.
- **Sonarr's Xvid regex** changes from `(?i)[-. ]Xvid` to `\b(Xvid)\b` (op 4).
