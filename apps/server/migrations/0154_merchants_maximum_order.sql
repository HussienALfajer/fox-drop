ALTER TABLE "merchants"."restaurants" ADD COLUMN "maximum_order" bigint;--> statement-breakpoint
ALTER TABLE "merchants"."restaurants" ADD COLUMN "maximum_order_currency" text;--> statement-breakpoint
ALTER TABLE "merchants"."restaurants" ADD CONSTRAINT "restaurants_maximum_order" CHECK ("merchants"."restaurants"."maximum_order" > 0);--> statement-breakpoint
ALTER TABLE "merchants"."restaurants" ADD CONSTRAINT "restaurants_maximum_order_currency" CHECK (("merchants"."restaurants"."maximum_order" IS NULL) = ("merchants"."restaurants"."maximum_order_currency" IS NULL));