-- 1. Create Product Model
WITH new_model AS (
  INSERT INTO product_models (category, name, drawing_family_id)
  SELECT '継手', '異径ソケット', id
  FROM drawing_families 
  WHERE name = '異径ソケット'
  LIMIT 1
  RETURNING id
)
-- 2. Link existing Material to the new Product Model
UPDATE materials
SET product_model_id = (SELECT id FROM new_model)
WHERE name = '異径ソケット 20x13';
