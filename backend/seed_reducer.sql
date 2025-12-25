-- Create Drawing Family for Reducing Socket
WITH new_family AS (
  INSERT INTO drawing_families (name, category, shape_type)
  VALUES ('異径ソケット', '継手', 'reducing_socket')
  RETURNING id
),
-- Create Drawing Master (Default for Family)
new_master AS (
  INSERT INTO drawing_masters (drawing_family_id, size)
  SELECT id, NULL 
  FROM new_family
  RETURNING id
)
-- Create Material Master Linked to the new Drawing Master
INSERT INTO material_masters (category, name, size, unit_price, drawing_master_id, connection_type, connection_rules)
SELECT 
  '継手', 
  '異径ソケット 20x13', 
  '20x13', 
  350, -- Estimated price
  new_master.id, 
  'socket', 
  '{"shape_type": "reducing_socket"}'::jsonb
FROM new_master;
