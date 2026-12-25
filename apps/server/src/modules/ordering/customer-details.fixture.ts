import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { expect } from 'vitest';

// CU §5.3: a customer orders once «أكمل بياناتك» is saved, which accepts the
// terms in force too (CU §4.7).
export async function completeDetails(
  app: NestFastifyApplication,
  headers: Record<string, string>,
): Promise<void> {
  const saved = await app.inject({
    method: 'PUT',
    url: '/v1/customer/profile',
    headers,
    payload: {
      firstName: 'سامر',
      lastName: null,
      gender: 'male',
      birthday: null,
      acceptTerms: true,
    },
  });
  expect(saved.statusCode).toBe(200);
}
