-- HTB deliberate change: batch 3 of the upstream review, the WEB-DL tiebreakers (Dictionarry-Hub/database,
-- branch v2, ops 407, 411, 415 to 417, 423 to 425 and 428; head 49395e5). Steven took these in full on
-- 2026-12-05, knowing the BTN-tagged episodes lose their tie edge.
--
-- - ALLEYESONME, CHORTLE, FIEND and SWEY join WEB-DL Tier 3 (+60 in every profile).
-- - HHWEB moves from WEB-DL Tier 3 to Tier 4 (-20).
-- - BTN leaves WEB-DL Tier 4 (-40). BTN is a tracker tag, not a WEB-DL group. Its HDTV, Remux Tier 4 and
--   1080p Quality Tier 6 entries stay.
-- - Amazon, Movies Anywhere, Netflix and iTunes Enhancement no longer apply to Radarr WEBRips (upstream
--   423). The rest of upstream 423 (deleting 2160p iTunes, HBO Max and Disney+ Enhancement) is not taken.
-- Measured read-only on 2026-12-04: 1,933 BTN-tagged Sonarr episodes drop 40, 94 files gain 60, 61 HHWEB
-- files drop 20, one Radarr WEBRip drops 2,000 (already banned). Searches of the 14 movies and 529 episodes
-- whose score drops found no new upgrade. No score rows change.

INSERT INTO tags (name) VALUES ('Release Group') ON CONFLICT (name) DO NOTHING;
INSERT INTO tags (name) VALUES ('WEB-DL') ON CONFLICT (name) DO NOTHING;

-- WEB-DL Tier 3 additions (upstream 407, 411, 416, 417, 424, 425).
INSERT INTO regular_expressions (name, pattern, description, regex101_id) VALUES ('ALLEYESONME', '(?<=^|[\s.-])ALLEYESONME\b', NULL, NULL);
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('ALLEYESONME', 'Release Group');
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('ALLEYESONME', 'WEB-DL');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('WEB-DL Tier 3', 'ALLEYESONME', 'release_group', 'all', 0, 0);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('WEB-DL Tier 3', 'ALLEYESONME', 'ALLEYESONME');
INSERT INTO regular_expressions (name, pattern, description, regex101_id) VALUES ('CHORTLE', '(?<=^|[\s.-])CHORTLE\b', NULL, NULL);
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('CHORTLE', 'Release Group');
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('CHORTLE', 'WEB-DL');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('WEB-DL Tier 3', 'CHORTLE', 'release_group', 'all', 0, 0);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('WEB-DL Tier 3', 'CHORTLE', 'CHORTLE');
INSERT INTO regular_expressions (name, pattern, description, regex101_id) VALUES ('FIEND', '(?<=^|[\s.-])FIEND\b', NULL, NULL);
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('FIEND', 'Release Group');
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('FIEND', 'WEB-DL');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('WEB-DL Tier 3', 'FIEND', 'release_group', 'all', 0, 0);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('WEB-DL Tier 3', 'FIEND', 'FIEND');
INSERT INTO regular_expressions (name, pattern, description, regex101_id) VALUES ('SWEY', '(?<=^|[\s.-])SWEY\b', NULL, NULL);
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('SWEY', 'Release Group');
INSERT INTO regular_expression_tags (regular_expression_name, tag_name) VALUES ('SWEY', 'WEB-DL');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('WEB-DL Tier 3', 'SWEY', 'release_group', 'all', 0, 0);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('WEB-DL Tier 3', 'SWEY', 'SWEY');

-- HHWEB to WEB-DL Tier 4 (upstream 415).
DELETE FROM custom_format_conditions WHERE custom_format_name = 'WEB-DL Tier 3' AND name = 'HHWEB' AND type = 'release_group' AND arr_type = 'all' AND negate = 0 AND required = 0;
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('WEB-DL Tier 4', 'HHWEB', 'release_group', 'all', 0, 0);
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES ('WEB-DL Tier 4', 'HHWEB', 'HHWEB');

-- BTN out of WEB-DL Tier 4 (upstream 428).
DELETE FROM custom_format_conditions WHERE custom_format_name = 'WEB-DL Tier 4' AND name = 'BTN' AND type = 'release_group' AND arr_type = 'all' AND negate = 0 AND required = 0;

-- Streaming enhancements skip Radarr WEBRips (upstream 423).
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('Amazon Enhancement', 'WEBRip', 'source', 'radarr', 1, 1);
INSERT INTO condition_sources (custom_format_name, condition_name, source) VALUES ('Amazon Enhancement', 'WEBRip', 'webrip');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('Movies Anywhere Enhancement', 'WEBRip', 'source', 'radarr', 1, 1);
INSERT INTO condition_sources (custom_format_name, condition_name, source) VALUES ('Movies Anywhere Enhancement', 'WEBRip', 'webrip');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('Netflix Enhancement', 'WEBRip', 'source', 'radarr', 1, 1);
INSERT INTO condition_sources (custom_format_name, condition_name, source) VALUES ('Netflix Enhancement', 'WEBRip', 'webrip');
INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES ('iTunes Enhancement', 'WEBRip', 'source', 'radarr', 1, 1);
INSERT INTO condition_sources (custom_format_name, condition_name, source) VALUES ('iTunes Enhancement', 'WEBRip', 'webrip');

-- Custom format tests (v2 Testing tab).
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('WEB-DL Tier 3', 'Movie 2024 2160p MA WEB-DL DDP5.1 HDR H.265-ALLEYESONME', 'movie', 1, 'Upstream 417');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('WEB-DL Tier 3', 'Jackass.S01E01.Poo.Cocktail.1080p.PMTP.WEB-DL.AAC2.0.H.264-FIEND', 'series', 1, 'Upstream 425');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('WEB-DL Tier 3', 'Crash.Landing.on.You.S01E01.2160p.NF.WEB-DL.DDP2.0.HEVC-HHWEB', 'series', 0, 'HHWEB moved to Tier 4 (upstream 415)');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('WEB-DL Tier 4', 'Crash.Landing.on.You.S01E01.2160p.NF.WEB-DL.DDP2.0.HEVC-HHWEB', 'series', 1, 'Upstream 415');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('WEB-DL Tier 4', 'This.Old.House.S24E01.1080p.WEB-DL.AAC2.0.x264-BTN', 'series', 0, 'BTN is a tracker tag (upstream 428)');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Amazon Enhancement', 'Movie.2009.1080p.AMZN.WEBRip.DD2.0.x264-NTb', 'movie', 0, 'Radarr WEBRip (upstream 423)');
INSERT INTO custom_format_tests (custom_format_name, title, type, should_match, description) VALUES ('Amazon Enhancement', 'Movie.2009.1080p.AMZN.WEB-DL.DDP5.1.H.264-NTb', 'movie', 1, 'Radarr WEB-DL still enhanced');
