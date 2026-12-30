ALTER TABLE "ordering"."orders" DROP CONSTRAINT "orders_label_values";--> statement-breakpoint
ALTER TABLE "ordering"."orders" ADD COLUMN "pay_with" bigint;--> statement-breakpoint
-- The columns by name alone: a check on a partitioned table goes to its
-- partitions, where PostgreSQL refuses the parent's name.
ALTER TABLE "ordering"."orders" ADD CONSTRAINT "orders_pay_with" CHECK ("pay_with" IS NULL OR ("pay_with" > 0 AND "pay_in" IS NOT NULL));--> statement-breakpoint
ALTER TABLE "ordering"."orders" ADD CONSTRAINT "orders_label_values" CHECK ("label" IS NULL OR "label" IN ('home', 'work', 'family', 'other'));
