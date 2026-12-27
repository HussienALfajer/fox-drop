ALTER TABLE "content"."categories" ADD COLUMN "drawing" text;--> statement-breakpoint
ALTER TABLE "content"."categories" ADD CONSTRAINT "categories_drawing" CHECK ("content"."categories"."drawing" ~ '^[a-z0-9-]{1,40}$');--> statement-breakpoint
-- Slice D.18a (owner decision 2026-12-27): the active categories the app
-- already has a drawing for get it by their exact name; the owner chooses the
-- others' in «التصنيفات».
UPDATE content.categories SET drawing = known.drawing
FROM (VALUES
  ('شاورما', 'shawarma'),
  ('برغر', 'burger'),
  ('مشاوي', 'kebab'),
  ('بيتزا', 'pizza'),
  ('فلافل', 'falafel'),
  ('حلويات', 'knafeh'),
  ('دجاج', 'chicken'),
  ('عصائر', 'juice')
) AS known (name, drawing)
WHERE categories.active AND categories.name = known.name;
