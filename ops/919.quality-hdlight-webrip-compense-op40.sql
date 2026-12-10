-- [fork shirka.org] HDLight WEBRip garde son palier WEBRip dans les profils Quality FR (compensation de l'op amont 40).
--
-- L'op amont 40 (exclude-hdlight-from-1080p-webrip, fusionnee le 2026-12-10) ajoute a '1080p WEBRip' une condition
-- 'Not HDLight' requise, pour eviter le double comptage '1080p WEBRip' (850 000) + '1080p HDLight WEBRip' (930 000)
-- dans les profils qui scorent les deux (amont : '1080p Efficient FR').
--
-- Effet de bord chez nous : l'op 901 a rendu 'HDLight' NEUTRE (0, et non banni) dans '1080p Quality HDR FR' et
-- '1080p Quality FR', pour qu'un encode HDLight soit note comme l'encode plein de meme source. Ces deux profils ne
-- scorent PAS '1080p HDLight WEBRip'. Apres l'op 40, un HDLight WEBRip n'y touche donc plus AUCUN palier de source :
-- 850 000 -> 0, sous le minimum (20 000), donc refuse et remplacable par n'importe quoi. C'est un bannissement de
-- fait, contraire a l'intention de l'op 901 ; et ces profils n'avaient aucun double comptage a corriger.
--
-- Correctif : un custom format dedie {1080p, source WEBRip, HDLight}, tous requis, score a la valeur de
-- '1080p WEBRip' du MEME profil (850 000), sur le seul perimetre de l'op 901 (HDLight a 0). Le total d'un HDLight
-- WEBRip redevient exactement celui d'avant la fusion ; rien d'autre ne bouge :
--   - '1080p HDLight WEBRip' n'est PAS reutilise : ses deux sources sont non requises (WEB-DL OU WEBRip), il
--     matcherait aussi un HDLight WEB-DL, qui garde '1080p WEB-DL' (860 000) => double comptage a 1 710 000 ;
--   - '1080p Compact FR' / '1080p Compact VO' ne scorent pas '1080p WEBRip' : non touches ;
--   - '1080p Efficient FR' (non deploye) garde le correctif amont tel quel.
--
-- Mesure au banc (schema 1.1.0 + ops, noms reels des *arr) : 1 grab concerne sur 6 000 (Enrage, HDLight WEBRip
-- VFQ, deja banni par 'French VFQ'), 0 fichier en place ; la compensation est preventive.
--
-- Gardes : le score n'est pose que si '1080p WEBRip' porte bien la condition 'Not HDLight' (sans elle, l'op se
-- desarme d'elle-meme au lieu de creer un double comptage) et que 'HDLight' vaut 0 dans le profil.
-- Idempotente : insertions gardees par NOT EXISTS.

INSERT INTO custom_formats (name, description, include_in_rename)
SELECT 'Shirka - 1080p WEBRip HDLight',
       'HDLight 1080p de source WEBRip : palier WEBRip des profils Quality FR ou HDLight est neutre (op 901). Compense l''op amont 40.',
       0
WHERE NOT EXISTS (SELECT 1 FROM custom_formats WHERE name = 'Shirka - 1080p WEBRip HDLight');

INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required)
SELECT 'Shirka - 1080p WEBRip HDLight', '1080p', 'resolution', 'all', 0, 1
WHERE NOT EXISTS (SELECT 1 FROM custom_format_conditions
                  WHERE custom_format_name = 'Shirka - 1080p WEBRip HDLight' AND name = '1080p');
INSERT INTO condition_resolutions (custom_format_name, condition_name, resolution)
SELECT 'Shirka - 1080p WEBRip HDLight', '1080p', '1080p'
WHERE NOT EXISTS (SELECT 1 FROM condition_resolutions
                  WHERE custom_format_name = 'Shirka - 1080p WEBRip HDLight' AND condition_name = '1080p');

INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required)
SELECT 'Shirka - 1080p WEBRip HDLight', 'WEBRip', 'source', 'all', 0, 1
WHERE NOT EXISTS (SELECT 1 FROM custom_format_conditions
                  WHERE custom_format_name = 'Shirka - 1080p WEBRip HDLight' AND name = 'WEBRip');
INSERT INTO condition_sources (custom_format_name, condition_name, source)
SELECT 'Shirka - 1080p WEBRip HDLight', 'WEBRip', 'webrip'
WHERE NOT EXISTS (SELECT 1 FROM condition_sources
                  WHERE custom_format_name = 'Shirka - 1080p WEBRip HDLight' AND condition_name = 'WEBRip');

INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required)
SELECT 'Shirka - 1080p WEBRip HDLight', 'HDLight', 'release_title', 'all', 0, 1
WHERE NOT EXISTS (SELECT 1 FROM custom_format_conditions
                  WHERE custom_format_name = 'Shirka - 1080p WEBRip HDLight' AND name = 'HDLight');
INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name)
SELECT 'Shirka - 1080p WEBRip HDLight', 'HDLight', 'HDLight'
WHERE NOT EXISTS (SELECT 1 FROM condition_patterns
                  WHERE custom_format_name = 'Shirka - 1080p WEBRip HDLight' AND condition_name = 'HDLight');

INSERT INTO quality_profile_custom_formats (quality_profile_name, custom_format_name, arr_type, score)
SELECT w.quality_profile_name, 'Shirka - 1080p WEBRip HDLight', w.arr_type, w.score
FROM quality_profile_custom_formats w
WHERE w.quality_profile_name IN ('1080p Quality HDR FR', '1080p Quality FR')
  AND w.custom_format_name = '1080p WEBRip'
  AND EXISTS (SELECT 1 FROM quality_profile_custom_formats h
              WHERE h.quality_profile_name = w.quality_profile_name
                AND h.custom_format_name = 'HDLight' AND h.score = 0)
  AND EXISTS (SELECT 1 FROM custom_format_conditions c
              WHERE c.custom_format_name = '1080p WEBRip' AND c.name = 'Not HDLight'
                AND c.type = 'release_title' AND c.negate = 1 AND c.required = 1)
  AND NOT EXISTS (SELECT 1 FROM quality_profile_custom_formats q
                  WHERE q.quality_profile_name = w.quality_profile_name
                    AND q.custom_format_name = 'Shirka - 1080p WEBRip HDLight'
                    AND q.arr_type = w.arr_type);
