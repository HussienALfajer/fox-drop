import { queryOptions, useMutation, useQueryClient } from '@tanstack/react-query';
import type { components } from '@fox-drop/api-schema';
import { api } from './api.js';
import { CONTENT_READ } from './content.js';
import { type AdminSession, can } from './session.js';

// AP §6.2, §9.13 «التصنيفات»: OWN and DATA edit them (content.categories),
// OPS reads them (content.read).
export const CONTENT_CATEGORIES = 'content.categories';

export function canSeeCategories(session: AdminSession | null | undefined): boolean {
  return can(session, CONTENT_READ) || can(session, CONTENT_CATEGORIES);
}

export function canEditCategories(session: AdminSession | null | undefined): boolean {
  return can(session, CONTENT_CATEGORIES);
}

export type Category = components['schemas']['AdminCategoryDto_Output'];

// «الرسم في التطبيق»: the drawings the customer app has for a category, the
// server's list, in the order the select offers them.
export const categoryDrawings = [
  'shawarma',
  'burger',
  'kebab',
  'pizza',
  'falafel',
  'knafeh',
  'chicken',
  'juice',
] as const;
export type CategoryDrawing = (typeof categoryDrawings)[number];

export function isCategoryDrawing(code: string): code is CategoryDrawing {
  return (categoryDrawings as readonly string[]).includes(code);
}

// The refusals the pages explain; anything else is a thrown error.
export type CategoryRefusal =
  'duplicate_label' | 'invalid_order' | 'invalid_value' | 'unknown_category';
const refusals: readonly string[] = [
  'duplicate_label',
  'invalid_order',
  'invalid_value',
  'unknown_category',
] satisfies CategoryRefusal[];

export type CategoryResult = { status: 'saved' } | { status: 'refused'; refusal: CategoryRefusal };

function refused(error: unknown, status: number): CategoryResult {
  const refusal = (error as { error?: unknown } | undefined)?.error;
  if (status === 400 && typeof refusal === 'string' && refusals.includes(refusal)) {
    return { status: 'refused', refusal: refusal as CategoryRefusal };
  }
  throw new Error(`category edit failed with ${status}`);
}

export const CATEGORIES_KEY = ['content', 'categories'] as const;

// Every category in its order, removed ones included.
export const categoriesQuery = queryOptions({
  queryKey: CATEGORIES_KEY,
  queryFn: async (): Promise<Category[]> => {
    const { data } = await api.GET('/v1/admin/content/categories');
    if (!data) throw new Error('The categories read failed.');
    return data.categories;
  },
});

function useCategoryEdit<Input>(
  key: readonly string[],
  run: (input: Input) => Promise<CategoryResult>,
) {
  const client = useQueryClient();
  return useMutation({
    mutationFn: run,
    // Pending until the list is read again, so a page that then drops its own
    // draft shows what was saved, never the value before it.
    onSuccess: async (result) => {
      if (result.status === 'saved') await client.invalidateQueries({ queryKey: key });
    },
  });
}

export function useAddCategory() {
  return useCategoryEdit(CATEGORIES_KEY, async (name: string) => {
    const { data, error, response } = await api.POST('/v1/admin/content/categories', {
      body: { name: name.trim() },
    });
    return data ? { status: 'saved' } : refused(error, response.status);
  });
}

// Without `drawing` the category keeps the one it has: the page sends it only
// when it was changed.
export function useUpdateCategory() {
  return useCategoryEdit(
    CATEGORIES_KEY,
    async (input: {
      categoryId: string;
      name: string;
      active: boolean;
      drawing?: string | null;
    }) => {
      const { data, error, response } = await api.PUT('/v1/admin/content/categories/{categoryId}', {
        params: { path: { categoryId: input.categoryId } },
        body: {
          name: input.name.trim(),
          active: input.active,
          ...(input.drawing === undefined ? {} : { drawing: input.drawing }),
        },
      });
      return data ? { status: 'saved' } : refused(error, response.status);
    },
  );
}

export function useReorderCategories() {
  return useCategoryEdit(CATEGORIES_KEY, async (ids: string[]) => {
    const { data, error, response } = await api.POST('/v1/admin/content/categories/order', {
      body: { ids },
    });
    return data ? { status: 'saved' } : refused(error, response.status);
  });
}
