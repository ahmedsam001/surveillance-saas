-- Seed: the four v1 models and their verified v1 datasets (2026-12-07 audit).
-- Numbers are the audited figures from Final_Data/_QA_Reports — do not edit
-- without re-running QA.

INSERT INTO models (name, display_name, classes_json) VALUES
  ('fire_smoke',        'Fire & Smoke',
   '["fire","smoke"]'),
  ('flood_water',       'Flood / Water',
   '["water_leak","standing_water"]'),
  ('ppe_kitchen',       'PPE — Kitchen',
   '["hairnet","no_hairnet","chef_hat","glove","no_glove","mask","no_mask","apron","no_apron","chef_uniform"]'),
  ('ppe_construction',  'PPE — Construction',
   '["helmet","no_helmet","vest","no_vest","mask","no_mask","gloves","no_gloves","boots","no_boots","goggles","no_goggles","person"]');

INSERT INTO datasets (model_id, version, storage_path, image_count, box_count,
                      class_counts_json, qa_report_path, audit_status, notes) VALUES
  ((SELECT id FROM models WHERE name = 'fire_smoke'), 'v1',
   'CV_Models_Datasets/Final_Data/Fire_Smoke/fire_smoke_v1', 15086, 24036,
   '{"fire":16174,"smoke":7862}',
   'Final_Data/_QA_Reports/fire_smoke_v1_MERGE_REPORT.txt', 'pass',
   'Plus 999-image negatives library (755 fire / 244 non-fire).'),
  ((SELECT id FROM models WHERE name = 'flood_water'), 'v1',
   'CV_Models_Datasets/Final_Data/Flood_Water/flood_v1', 7393, 26370,
   '{"water_leak":7851,"standing_water":18519}',
   'Final_Data/_QA_Reports/flood_v1_MERGE_REPORT.txt', 'pass',
   '68 deliberate wet-surface negatives. Weakest model — custom indoor collection pending.'),
  ((SELECT id FROM models WHERE name = 'ppe_kitchen'), 'v1',
   'CV_Models_Datasets/Final_Data/PPE_Kitchen/ppe_kitchen_v1', 16115, 78353,
   '{"hairnet":13275,"no_hairnet":9739,"chef_hat":10440,"glove":6448,"no_glove":11845,"mask":4295,"no_mask":10978,"apron":574,"no_apron":606,"chef_uniform":10153}',
   'Final_Data/_QA_Reports/ppe_kitchen_v1_MERGE_REPORT.txt', 'pass',
   'gaezm source excluded (FAIL). Apron pair is the thinnest.'),
  ((SELECT id FROM models WHERE name = 'ppe_construction'), 'v1',
   'CV_Models_Datasets/Final_Data/PPE_Construction/ppe_construction_v1', 8999, 63209,
   '{"helmet":22961,"no_helmet":9287,"vest":4725,"no_vest":4105,"mask":1790,"no_mask":3332,"gloves":1262,"no_gloves":556,"boots":1428,"no_boots":115,"goggles":455,"no_goggles":411,"person":12782}',
   'Final_Data/_QA_Reports/ppe_construction_v1_MERGE_REPORT.txt', 'pass_with_notes',
   'Final audit: 3 test images at phash distance 4 from train — repair pending owner decision (2026-12-07: leave for now).');
