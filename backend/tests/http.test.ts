import type { AddressInfo } from 'node:net';
import { afterEach, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { MemoryCatalogRepository } from '../src/modules/catalog/infrastructure/persistence/MemoryCatalogRepository.js';
import { createTestAuth, TEST_USER } from './helpers/auth.js';

describe('API HTTP de catálogo', () => {
  const servers: Array<{ close: () => void }> = [];

  afterEach(() => {
    while (servers.length > 0) {
      servers.pop()?.close();
    }
  });

  async function startTestServer() {
    const repo = new MemoryCatalogRepository();
    const app = createApp(repo, await createTestAuth());
    const server = await new Promise<ReturnType<typeof app.listen>>((resolve) => {
      const s = app.listen(0, '127.0.0.1', () => resolve(s));
    });
    servers.push(server);
    const address = server.address() as AddressInfo;
    return { baseUrl: `http://127.0.0.1:${address.port}`, repo };
  }

  it('responde /health y realiza flujo CRUD completo con validación en backend', async () => {
    const { baseUrl } = await startTestServer();

    const healthRes = await fetch(`${baseUrl}/health`);
    expect(healthRes.status).toBe(200);
    expect(await healthRes.json()).toEqual({ status: 'ok', service: 'minimarket-backend' });

    const anonymousRes = await fetch(`${baseUrl}/api/categories`);
    expect(anonymousRes.status).toBe(401);

    const loginRes = await fetch(`${baseUrl}/api/auth/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(TEST_USER),
    });
    expect(loginRes.status).toBe(200);
    const { token } = (await loginRes.json()) as { token: string };
    const auth = `Bearer ${token}`;

    const catsRes = await fetch(`${baseUrl}/api/categories`, { headers: { Authorization: auth } });
    expect(catsRes.status).toBe(200);
    const cats = (await catsRes.json()) as Array<{ id: string; name: string }>;
    expect(cats).toHaveLength(5);

    const invalidRes = await fetch(`${baseUrl}/api/products`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: auth },
      body: JSON.stringify({
        categoryId: '1',
        name: '',
        unitOfMeasure: 'NIU',
        salePrice: -2,
        tracksExpiration: false,
        defaultVatAffectation: 'GRAVADO',
      }),
    });
    expect(invalidRes.status).toBe(400);

    const createRes = await fetch(`${baseUrl}/api/products`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: auth },
      body: JSON.stringify({
        categoryId: '3',
        name: 'Fideos Spaghetti 500 g',
        barcode: '7751112223334',
        unitOfMeasure: 'NIU',
        salePrice: 3.9,
        imageUrl: 'https://ejemplo.com/fideos.jpg',
        promotionalPrice: 3.4,
        promotionStartAt: '2026-01-01T00:00:00.000Z',
        promotionEndAt: '2026-12-31T23:59:59.000Z',
        tracksExpiration: true,
        defaultVatAffectation: 'GRAVADO',
      }),
    });
    expect(createRes.status).toBe(201);
    const created = (await createRes.json()) as { id: string; code: string; status: string };
    expect(created.code).toBe('ABA-001');
    expect(created.status).toBe('ACTIVO');

    const updateRes = await fetch(`${baseUrl}/api/products/${created.id}`, {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json', Authorization: auth },
      body: JSON.stringify({
        categoryId: '2',
        name: 'Fideos Editados',
        barcode: '7751112223334',
        unitOfMeasure: 'NIU',
        salePrice: 4.1,
        promotionalPrice: null,
        promotionStartAt: null,
        promotionEndAt: null,
        imageUrl: null,
        tracksExpiration: true,
        defaultVatAffectation: 'EXONERADO',
      }),
    });
    expect(updateRes.status).toBe(200);
    const updated = (await updateRes.json()) as { code: string; categoryName: string };
    expect(updated.code).toBe('ABA-001');
    expect(updated.categoryName).toBe('Lácteos');

    const disableRes = await fetch(`${baseUrl}/api/products/${created.id}/status`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', Authorization: auth },
      body: JSON.stringify({ status: 'INACTIVO' }),
    });
    expect(disableRes.status).toBe(200);
    expect(((await disableRes.json()) as { status: string }).status).toBe('INACTIVO');

    const notFoundRes = await fetch(`${baseUrl}/api/products/999999`, { headers: { Authorization: auth } });
    expect(notFoundRes.status).toBe(404);
  });
});
