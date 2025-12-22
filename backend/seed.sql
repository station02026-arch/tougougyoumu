-- Insert Drawing Master for Valve (Reverse Check)
INSERT INTO drawing_masters (name, shape_type, connection_rules)
VALUES (
  '逆止付', 
  'valve', 
  '{
    "ports": [
      { "position": [-25, 0], "type": "gmale", "gender": "male", "direction": [-1, 0] },
      { "position": [25, 0], "type": "gfemale", "gender": "female", "direction": [1, 0] }
    ]
  }'
);

-- Get the ID of the inserted drawing master (assuming it's the latest one or found by name)
-- Note: In a raw SQL run, we might not have variables easily. 
-- We'll assume the ID is handled by the application or manual lookup, 
-- but for a seed script we can use a subquery.

-- Insert Materials linked to the Valve Drawing Master
INSERT INTO materials (category, name, size, unit_price, connection_type, drawing_master_id)
SELECT 
  'バルブ', 
  '逆止付バルブ 13', 
  '13', 
  3500, 
  'Thread', 
  id
FROM drawing_masters 
WHERE name = '逆止付' AND shape_type = 'valve'
LIMIT 1;

INSERT INTO materials (category, name, size, unit_price, connection_type, drawing_master_id)
SELECT 
  'バルブ', 
  '逆止付バルブ 20', 
  '20', 
  4200, 
  'Thread', 
  id
FROM drawing_masters 
WHERE name = '逆止付' AND shape_type = 'valve'
LIMIT 1;

INSERT INTO materials (category, name, size, unit_price, connection_type, drawing_master_id)
SELECT 
  'バルブ', 
  '逆止付バルブ 25', 
  '25', 
  5800, 
  'Thread', 
  id
FROM drawing_masters 
WHERE name = '逆止付' AND shape_type = 'valve'
LIMIT 1;
