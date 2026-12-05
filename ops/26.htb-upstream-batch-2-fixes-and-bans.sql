-- HTB deliberate change: batch 2 of the upstream review (Dictionarry-Hub/database, branch v2,
-- ops 382 to 430, head 49395e5). Steven chose these on 2026-12-04.
--
-- Taken:
--   - Bans: LACTATO (upstream 403, 404) and TOSSATO (upstream 413) join Banned Language Groups,
--     which every profile scores -999,999 on both Arrs. MAMA and VECTOR are already banned in
--     every profile through Banned Groups, so their move (upstream 429) is left out.
--   - False-ban fixes: Full Disc (401, 402) stops matching "PAL" inside words such as Palm or
--     Pale. One HTB difference: MPEG-2 keeps its hyphen. Upstream's MPEG[-]?2 also matches the
--     [MPEG2] codec tag in the Arrs' file names and would ban 15 DVD and Raw-HD files in the
--     library (measured 2026-12-04). German DL (397) skips "WEB DL" and "WEB.DL". Atmos (398)
--     needs a word end after ATMOS, so "Atmosphere" stops scoring Atmos.
--   - 540p counts as 576p (391): 540p WEB-DLs score as 576p WEB-DL.
--   - Regex tidy with no behavior change (394, 395, 399): outer capture groups dropped from CAM,
--     Extras and Upscale, (\b|\d) becomes \b in Theatrical and Extended Edition, UHD Bluray
--     spacing. Keeps future upstream ops, which only update a pattern that still has its old
--     value, applying cleanly here.
--   - 2160p Efficient only: QxR and TAoE formats match the member groups after the year (Radarr)
--     or the season or resolution tag (Sonarr), and QxR formats skip HONE (386 to 389, 395, 426).
--     HTB's own QxR WEBs and TAoE WEBs get the same fix. Their x265 (Efficient) condition is kept;
--     upstream's codec swap belongs to the codec change Steven skipped. One HTB difference: the
--     2160p WEB-DL (Efficient) guard uses the Sonarr regex on Sonarr, because upstream's Radarr
--     regex matches episode titles such as "Ghost in the Machines" (107 library files).
--   - 2160p Efficient only: XEBEC and DUSKLiGHT join 1080p WEB-DL HEVC Tier 1 (382, 383).
-- Not taken: upstream's codec simplification (conflicts with op 15), the Theatrical negation
--   removal (conflicts with op 24). Held: Blu-ray tier groups, UHD exceptions, Disney+
--   Enhancement, tidy-only deletions. The WEB-DL tiebreakers and WEBRip streaming change are op 27.
-- No score changes. Custom format tests at the end document the intended matches.

INSERT INTO tags (name) VALUES ('Release Group') ON CONFLICT (name) DO NOTHING;
INSERT INTO tags (name) VALUES ('Remux') ON CONFLICT (name) DO NOTHING;
INSERT INTO tags (name) VALUES ('WEB-DL') ON CONFLICT (name) DO NOTHING;
INSERT INTO tags (name) VALUES ('HEVC') ON CONFLICT (name) DO NOTHING;

-- Bans (upstream 403, 404, 413).
INSERT INTO regular_expressions (name, pattern, description, regex101_id) VALUES ('LACTATO', '(?<=^|[\s.-])LACTATO\b', NULL, NULL);
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('LACTATO', 'Release Group');
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('LACTATO', 'Remux');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('Banned Language Groups', 'LACTATO', 'release_group', 'all', 0, 0);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('Banned Language Groups', 'LACTATO', 'LACTATO');
INSERT INTO regular_expressions (name, pattern, description, regex101_id) VALUES ('TOSSATO', '(?<=^|[\s.-])TOSSATO\b', NULL, NULL);
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('TOSSATO', 'Release Group');
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('TOSSATO', 'WEB-DL');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('Banned Language Groups', 'TOSSATO', 'release_group', 'all', 0, 0);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('Banned Language Groups', 'TOSSATO', 'TOSSATO');

-- Pattern fixes and tidy (upstream 391, 394, 395, 397 to 399, 401, 402). Each update applies only
-- while HTB still has upstream's previous pattern.
-- Full Disc: upstream's pattern, except MPEG-2 keeps its hyphen (HTB file names carry [MPEG2]).
UPDATE regular_expressions SET pattern = '^(?!.*\b((?<!HD[-_. ]|HD)DVD|BDRip|MKV|XviD|WMV|d3g|(BD)?REMUX|^(?=.*1080p)(?=.*HEVC)|[xh][-_. ]?26[45]|German.*[DM]L|((?<=\d{4}).*German.*([DM]L)?)(?=.*\b(AVC|HEVC|VC[-_. ]?1|MVC|MPEG[-_. ]?2)\b))\b)(((?=.*\b(Blu[-_. ]?ray|BD|HD[-_. ]?DVD)\b)(?=.*\b(AVC|HEVC|VC[-_. ]?1|MVC|MPEG[-_. ]?2|BDMV|ISO)\b))|^((?=.*\b(((?=.*\b((.*_)?COMPLETE.*|Dis[ck])\b)(?=.*(Blu[-_. ]?ray|HD[-_. ]?DVD)))|3D[-_. ]?BD|BR[-_. ]?DISK|Full[-_. ]?Blu[-_. ]?ray|^((?=.*((BD|UHD)[-_. ]?(25|50|66|100|ISO)))))))).*|(AVC|DVD5|DVD9|MPEG-2|NTSC|\bPAL\b|VC[-]?1|VOB[-_. ]?IFO|COMPLETE[-_. ]?(UHD)?[-_. ]?BLU[-_. ]?RAY|BR[-]?DISK)' WHERE name = 'Full Disc' AND pattern = '^(?!.*\b((?<!HD[._ -]|HD)DVD|BDRip|MKV|XviD|WMV|d3g|BDREMUX|REMUX|^(?=.*1080p)(?=.*HEVC)|[xh][-_. ]?26[45]|German.*DL|((?<=\d{4}).*German.*(DL)?)(?=.*\b(AVC|HEVC|VC[-_. ]?1|MVC|MPEG[-_. ]?2)\b))\b)(((?=.*\b(Blu[-_. ]?ray|BD|HD[-_. ]?DVD)\b)(?=.*\b(AVC|HEVC|VC[-_. ]?1|MVC|MPEG[-_. ]?2|BDMV|ISO)\b))|^((?=.*\b(^((?=.*\b((.*_)?COMPLETE.*|Dis[ck])\b)(?=.*(Blu[-_. ]?ray|HD[-_. ]?DVD)))|3D[-_. ]?BD|BR[-_. ]?DISK|Full[-_. ]?Blu[-_. ]?ray|^((?=.*((BD|UHD)[-_. ]?(25|50|66|100|ISO)))))))).*|(?i)(DVD9|DVD5|NTSC|PAL|VOB IFO|VC-1|AVC|MPEG-2|\bCOMPLETE[-.\s]?(?:UHD[-.\s])?BLU[-.\s]?RAY\b|\bCOMPLETE BLU[-]?RAY\b|\bBR-Disk\b)';
UPDATE regular_expressions SET pattern = '(?=.*\bGERMAN\b)(?=.*\b(?<!WEB[ ._-])[DM]L\b).*' WHERE name = 'German DL' AND pattern = '(?=.*\bGERMAN\b)(?=.*\b(?<!WEB-)[DM]L\b).*';
UPDATE regular_expressions SET pattern = '\b(ATMOS|DDPA)(\b|\d)' WHERE name = 'Atmos' AND pattern = '\bATMOS|DDPA(\b|\d)';
UPDATE regular_expressions SET pattern = '\b(540p|576p)\b' WHERE name = '576p' AND pattern = '\b(576p)\b';
UPDATE regular_expressions SET pattern = '(?<=\b[12]\d{3}\b).*\b((AC3)?(LD|MD)|CAM[ ._-]?(Rip)?|DCP(RIP)?|DVD[ ._-]?(SCR(EENER)?)|HD[ ._-]?(CAM|SCR|TC|TS)|(LINE|MIC)[ ._-]?DUBBED|SCREENER|(TC|TS)(Rip)?|TELE(CINE|SYNC)|WORKPRINT)\b' WHERE name = 'CAM' AND pattern = '(?<=\b[12]\d{3}\b).*(\b((AC3)?(LD|MD)|CAM[ ._-]?(Rip)?|DCP(RIP)?|DVD[ ._-]?(SCR(EENER)?)|HD[ ._-]?(CAM|SCR|TC|TS)|(LINE|MIC)[ ._-]?DUBBED|SCREENER|(TC|TS)(Rip)?|TELE(CINE|SYNC)|WORKPRINT)\b)';
UPDATE regular_expressions SET pattern = '(?<=\b[12]\d{3}\b).*\b(Extra(s)?|Bonus|Deleted[ ._-]?Scene(s)?|Extended[ ._-]?Clip(s)?|Special[ ._-]?Feature(s)?)\b' WHERE name = 'Movie Extras' AND pattern = '(?<=\b[12]\d{3}\b).*(\b(Extra(s)?|Bonus|Deleted[ ._-]?Scene(s)?|Extended[ ._-]?Clip(s)?|Special[ ._-]?Feature(s)?)\b)';
UPDATE regular_expressions SET pattern = '(?<=\b(?:S\d{1,3}|\d{3,4}p)\b).*\b(Extra(s)?|Bonus|Deleted[ ._-]?Scene(s)?|Extended[ ._-]?Clip(s)?|Special[ ._-]?Feature(s)?)\b' WHERE name = 'TV Extras' AND pattern = '(?<=\b(?:S\d{1,3}|\d{3,4}p)\b).*(\b(Extra(s)?|Bonus|Deleted[ ._-]?Scene(s)?|Extended[ ._-]?Clip(s)?|Special[ ._-]?Feature(s)?)\b)';
UPDATE regular_expressions SET pattern = '(?<=\b[12]\d{3}\b).*\b(AI(US)?[ ._-]?(Enhanced)?|Up[ ._-]?scale(d)?|Re[ ._-]?Grade(d)?|Topaz[ ._-]?Enhanced)\b' WHERE name = 'Movie Upscale' AND pattern = '(?<=\b[12]\d{3}\b).*(\b(AI(US)?[ ._-]?(Enhanced)?|Up[ ._-]?scale(d)?|Re[ ._-]?Grade(d)?|Topaz[ ._-]?Enhanced)\b)';
UPDATE regular_expressions SET pattern = '(?<=\b(?:S\d{1,3}|\d{3,4}p)\b).*\b(AI(US)?[ ._-]?(Enhanced)?|Up[ ._-]?scale(d)?|Re[ ._-]?Grade(d)?|Topaz[ ._-]?Enhanced)\b' WHERE name = 'TV Upscale' AND pattern = '(?<=\b(?:S\d{1,3}|\d{3,4}p)\b).*(\b(AI(US)?[ ._-]?(Enhanced)?|Up[ ._-]?scale(d)?|Re[ ._-]?Grade(d)?|Topaz[ ._-]?Enhanced)\b)';
UPDATE regular_expressions SET pattern = '(?<=\b[12]\d{3}\b).*\b(Theatrical)\b' WHERE name = 'Theatrical Edition' AND pattern = '(?<=\b[12]\d{3}\b).*\b(Theatrical)(\b|\d)';
UPDATE regular_expressions SET pattern = '(?<=\b[12]\d{3}\b).*\b(Extended)\b' WHERE name = 'Extended Edition' AND pattern = '(?<=\b[12]\d{3}\b).*\b(Extended)(\b|\d)';
UPDATE regular_expressions SET pattern = '\bUHD[ ._-]?Blu[-]?Ray\b' WHERE name = 'UHD Bluray' AND pattern = '\bUHD[-_.\s]?Blu[-]?Ray\b';
UPDATE regular_expressions SET pattern = '\bUHD[ ._-]?(Blu[-]?Ray|BD?Rip)\b' WHERE name = 'UHD Bluray (Efficient)' AND pattern = '\b(UHD[-_.\s]?Blu[-]?Ray)|(UHD[-_.\s]?BD?Rip)\b';

-- QxR and TAoE title matching (upstream 386 to 389, 395, 426). 2160p Efficient scores these formats.
INSERT INTO regular_expressions (name, pattern, description, regex101_id) VALUES ('QxR (Radarr)', '(?<=\b[12]\d{3}\b).*\b(QxR|afm72|Bandi|Bluespots|Celdra|FreetheFish|Garshasp|Ghost|Ime|Kappa|Langbard|LION|Panda|MONOLITH|Natty|r00t|RCVR|RZeroX|SAMPA|Silence|t3nzin|Tigole|YOGI)\b', NULL, NULL);
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('QxR (Radarr)', 'HEVC');
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('QxR (Radarr)', 'Release Group');
INSERT INTO regular_expressions (name, pattern, description, regex101_id) VALUES ('QxR (Sonarr)', '(?<=\b(?:S\d{1,3}|\d{3,4}p)\b).*\b(QxR|afm72|Bandi|Bluespots|Celdra|FreetheFish|Garshasp|Ghost|Ime|Kappa|Langbard|LION|Panda|MONOLITH|Natty|r00t|RCVR|RZeroX|SAMPA|Silence|t3nzin|Tigole|YOGI)\b', NULL, NULL);
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('QxR (Sonarr)', 'HEVC');
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('QxR (Sonarr)', 'Release Group');
INSERT INTO regular_expressions (name, pattern, description, regex101_id) VALUES ('TAoE (Radarr)', '(?<=\b[12]\d{3}\b).*\b(TAoE|Ainz|AJJMIN|ANONAZ|ArcX|bccornfo|DNU|DrainedDay|DUHIT|Erie|Frys|Goki|HxD|jb2049|JBENT|Nostradamus|r0b0t|Species180|TheSickle|xtrem3x|WEM)\b', NULL, NULL);
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('TAoE (Radarr)', 'HEVC');
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('TAoE (Radarr)', 'Release Group');
INSERT INTO regular_expressions (name, pattern, description, regex101_id) VALUES ('TAoE (Sonarr)', '(?<=\b(?:S\d{1,3}|\d{3,4}p)\b).*\b(TAoE|Ainz|AJJMIN|ANONAZ|ArcX|bccornfo|DNU|DrainedDay|DUHIT|Erie|Frys|Goki|HxD|jb2049|JBENT|Nostradamus|r0b0t|Species180|TheSickle|xtrem3x|WEM)\b', NULL, NULL);
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('TAoE (Sonarr)', 'HEVC');
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('TAoE (Sonarr)', 'Release Group');
DELETE FROM custom_format_conditions WHERE custom_format_name = 'QxR Bluray' AND name = 'QxR' AND type = 'release_title';
UPDATE custom_format_conditions SET name = 'QxR' WHERE custom_format_name = 'QxR Bluray' AND name = 'Release Group' AND type = 'release_group' AND negate = 1;
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR Bluray', 'QxR (Radarr)', 'release_title', 'radarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR Bluray', 'QxR (Radarr)', 'QxR (Radarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR Bluray', 'QxR (Sonarr)', 'release_title', 'sonarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR Bluray', 'QxR (Sonarr)', 'QxR (Sonarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR Bluray', 'HONE', 'release_title', 'all', 1, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR Bluray', 'HONE', 'HONE');
DELETE FROM custom_format_conditions WHERE custom_format_name = 'QxR Blurays' AND name = 'QxR' AND type = 'release_title';
UPDATE custom_format_conditions SET name = 'QxR' WHERE custom_format_name = 'QxR Blurays' AND name = 'Release Group' AND type = 'release_group' AND negate = 1;
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR Blurays', 'QxR (Radarr)', 'release_title', 'radarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR Blurays', 'QxR (Radarr)', 'QxR (Radarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR Blurays', 'QxR (Sonarr)', 'release_title', 'sonarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR Blurays', 'QxR (Sonarr)', 'QxR (Sonarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR Blurays', 'HONE', 'release_title', 'all', 1, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR Blurays', 'HONE', 'HONE');
DELETE FROM custom_format_conditions WHERE custom_format_name = 'QxR WEB' AND name = 'QxR' AND type = 'release_title';
UPDATE custom_format_conditions SET name = 'QxR' WHERE custom_format_name = 'QxR WEB' AND name = 'Release Group' AND type = 'release_group' AND negate = 1;
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR WEB', 'QxR (Radarr)', 'release_title', 'radarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR WEB', 'QxR (Radarr)', 'QxR (Radarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR WEB', 'QxR (Sonarr)', 'release_title', 'sonarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR WEB', 'QxR (Sonarr)', 'QxR (Sonarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR WEB', 'HONE', 'release_title', 'all', 1, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR WEB', 'HONE', 'HONE');
DELETE FROM custom_format_conditions WHERE custom_format_name = 'QxR WEBs' AND name = 'QxR' AND type = 'release_title';
UPDATE custom_format_conditions SET name = 'QxR' WHERE custom_format_name = 'QxR WEBs' AND name = 'Release Group' AND type = 'release_group' AND negate = 1;
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR WEBs', 'QxR (Radarr)', 'release_title', 'radarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR WEBs', 'QxR (Radarr)', 'QxR (Radarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR WEBs', 'QxR (Sonarr)', 'release_title', 'sonarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR WEBs', 'QxR (Sonarr)', 'QxR (Sonarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('QxR WEBs', 'HONE', 'release_title', 'all', 1, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('QxR WEBs', 'HONE', 'HONE');
DELETE FROM custom_format_conditions WHERE custom_format_name = 'TAoE Bluray' AND name = 'TAoE' AND type = 'release_title';
UPDATE custom_format_conditions SET name = 'TAoE' WHERE custom_format_name = 'TAoE Bluray' AND name = 'Release Group' AND type = 'release_group' AND negate = 1;
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('TAoE Bluray', 'TAoE (Radarr)', 'release_title', 'radarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('TAoE Bluray', 'TAoE (Radarr)', 'TAoE (Radarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('TAoE Bluray', 'TAoE (Sonarr)', 'release_title', 'sonarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('TAoE Bluray', 'TAoE (Sonarr)', 'TAoE (Sonarr)');
DELETE FROM custom_format_conditions WHERE custom_format_name = 'TAoE Blurays' AND name = 'TAoE' AND type = 'release_title';
UPDATE custom_format_conditions SET name = 'TAoE' WHERE custom_format_name = 'TAoE Blurays' AND name = 'Release Group' AND type = 'release_group' AND negate = 1;
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('TAoE Blurays', 'TAoE (Radarr)', 'release_title', 'radarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('TAoE Blurays', 'TAoE (Radarr)', 'TAoE (Radarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('TAoE Blurays', 'TAoE (Sonarr)', 'release_title', 'sonarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('TAoE Blurays', 'TAoE (Sonarr)', 'TAoE (Sonarr)');
DELETE FROM custom_format_conditions WHERE custom_format_name = 'TAoE WEB' AND name = 'TAoE' AND type = 'release_title';
UPDATE custom_format_conditions SET name = 'TAoE' WHERE custom_format_name = 'TAoE WEB' AND name = 'Release Group' AND type = 'release_group' AND negate = 1;
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('TAoE WEB', 'TAoE (Radarr)', 'release_title', 'radarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('TAoE WEB', 'TAoE (Radarr)', 'TAoE (Radarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('TAoE WEB', 'TAoE (Sonarr)', 'release_title', 'sonarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('TAoE WEB', 'TAoE (Sonarr)', 'TAoE (Sonarr)');
DELETE FROM custom_format_conditions WHERE custom_format_name = 'TAoE WEBs' AND name = 'TAoE' AND type = 'release_title';
UPDATE custom_format_conditions SET name = 'TAoE' WHERE custom_format_name = 'TAoE WEBs' AND name = 'Release Group' AND type = 'release_group' AND negate = 1;
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('TAoE WEBs', 'TAoE (Radarr)', 'release_title', 'radarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('TAoE WEBs', 'TAoE (Radarr)', 'TAoE (Radarr)');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('TAoE WEBs', 'TAoE (Sonarr)', 'release_title', 'sonarr', 0, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('TAoE WEBs', 'TAoE (Sonarr)', 'TAoE (Sonarr)');
UPDATE custom_format_conditions SET arr_type = 'radarr' WHERE custom_format_name = '2160p WEB-DL (Efficient)' AND name = 'Not QxR Title' AND arr_type = 'all';
UPDATE condition_patterns SET regular_expression_name = 'QxR (Radarr)' WHERE custom_format_name = '2160p WEB-DL (Efficient)' AND condition_name = 'Not QxR Title' AND regular_expression_name = 'QxR (Title)';
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('2160p WEB-DL (Efficient)', 'Not QxR Title (Sonarr)', 'release_title', 'sonarr', 1, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('2160p WEB-DL (Efficient)', 'Not QxR Title (Sonarr)', 'QxR (Sonarr)');
UPDATE custom_format_conditions SET arr_type = 'radarr' WHERE custom_format_name = '2160p WEB-DL (Efficient)' AND name = 'Not TAoE Title' AND arr_type = 'all';
UPDATE condition_patterns SET regular_expression_name = 'TAoE (Radarr)' WHERE custom_format_name = '2160p WEB-DL (Efficient)' AND condition_name = 'Not TAoE Title' AND regular_expression_name = 'TAoE (Title)';
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('2160p WEB-DL (Efficient)', 'Not TAoE Title (Sonarr)', 'release_title', 'sonarr', 1, 1);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('2160p WEB-DL (Efficient)', 'Not TAoE Title (Sonarr)', 'TAoE (Sonarr)');

-- 1080p WEB-DL HEVC Tier 1 groups (upstream 382, 383). 2160p Efficient scores this format.
INSERT INTO regular_expressions (name, pattern, description, regex101_id) VALUES ('DUSKLiGHT', '(?<=^|[\s.-])DUSKLiGHT\b', NULL, NULL);
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('DUSKLiGHT', 'Release Group');
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('DUSKLiGHT', 'WEB-DL');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('1080p WEB-DL HEVC Tier 1', 'XEBEC', 'release_group', 'all', 0, 0);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('1080p WEB-DL HEVC Tier 1', 'XEBEC', 'XEBEC');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('1080p WEB-DL HEVC Tier 1', 'DUSKLiGHT', 'release_group', 'all', 0, 0);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('1080p WEB-DL HEVC Tier 1', 'DUSKLiGHT', 'DUSKLiGHT');

-- Custom format tests (v2 Testing tab).
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Full Disc', 'Palm Springs 2020 1080p BluRay DDP5.1 HEVC-GROUP', 'movie', 0, 'PAL inside a word is not a disc');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Full Disc', 'Pale Rider 1985 1080p BluRay DTS HEVC-GROUP', 'movie', 0, 'PAL inside a word is not a disc');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Full Disc', 'Movie 2020 PAL DVD9-GROUP', 'movie', 1, 'Real DVD disc');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Full Disc', 'The Paper Brigade (1996) [DVD][AC3 2.0][MPEG2]-RPG', 'movie', 0, 'Arr file name codec tag, not a disc (HTB keeps MPEG-2 hyphenated)');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Full Disc', 'Movie 2019 COMPLETE UHD BLURAY-GROUP', 'movie', 1, 'Real UHD disc');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Full Disc', 'Fallout.S01.DV.HDR.2160p.BluRay.TrueHDA.7.1.HEVC-BROADCAST', 'series', 1, 'Disc set named HEVC (op 22)');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('German DL', 'The Good German 2006 1080p AMZN WEB DL DDP5.1 H.264-GROUP', 'movie', 0, 'WEB DL is not German DL');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('German DL', 'Movie 2020 German 1080p WEB.DL x264-GROUP', 'movie', 0, 'WEB.DL is not German DL');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('German DL', 'Movie 2020 GERMAN DL 1080p BluRay x264-GROUP', 'movie', 1, 'Real German DL');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Atmos', 'Atmosphere 2024 1080p WEB-DL DDP5.1 H.264-GROUP', 'movie', 0, 'Word starting with Atmos');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Atmos', 'Movie 2024 1080p WEB-DL DDP5.1 Atmos H.264-GROUP', 'movie', 1, 'Real Atmos tag');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Banned Language Groups', 'Movie 2024 1080p BluRay REMUX AVC DTS-HD MA 5.1-LACTATO', 'movie', 1, 'Upstream 404');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Banned Language Groups', 'Movie 2024 1080p WEB-DL DDP5.1 H.264-TOSSATO', 'movie', 1, 'Upstream 413');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('1080p WEB-DL HEVC Tier 1', 'Movie 2024 1080p AMZN WEB-DL DDP5.1 H.265-XEBEC', 'movie', 1, 'Upstream 382');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('1080p WEB-DL HEVC Tier 1', 'Movie 2024 1080p AMZN WEB-DL DDP5.1 H.265-DUSKLiGHT', 'movie', 1, 'Upstream 383');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('2160p WEB-DL (Efficient)', 'Futurama (1999) S06E16 Ghost in the Machines 2160p AMZN WEB-DL DDP5.1 H.265-NTb', 'series', 1, 'Episode title with a QxR member name is not a QxR release (HTB Sonarr guard)');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('2160p WEB-DL (Efficient)', 'Movie (2020) (2160p WEB-DL DDP5.1 HDR x265 10bit Tigole)', 'movie', 0, 'QxR member release');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('QxR Bluray', 'Movie.2020.1080p.BluRay.x265.10bit.AAC.5.1.Tigole-NOGRP', 'movie', 1, 'QxR member encode reposted under another group');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('QxR Bluray', 'Movie (2020) (1080p BluRay x265 10bit AAC 5.1 Tigole)', 'movie', 0, 'Parsed group is a QxR member, so the group tiers score it instead');
