import { test } from 'node:test';
import assert from 'node:assert/strict';
import { buildApp } from '../src/app.js';

async function start(isReady = async () => true) {
  const store = [];
  const notes = { list: async () => store, create: async (text) => (store.push({ text }), { text }) };
  const server = buildApp({ notes, isReady }).listen(0);
  await new Promise((r) => server.once('listening', r));
  return { server, base: `http://127.0.0.1:${server.address().port}` };
}

test('creates and lists notes', async () => {
  const { server, base } = await start();
  const created = await fetch(`${base}/notes`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ text: 'ship small images' }),
  });
  assert.equal(created.status, 201);
  assert.deepEqual(await (await fetch(`${base}/notes`)).json(), [{ text: 'ship small images' }]);
  server.close();
});

test('rejects empty notes', async () => {
  const { server, base } = await start();
  const res = await fetch(`${base}/notes`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ text: '  ' }),
  });
  assert.equal(res.status, 422);
  server.close();
});

test('readiness reflects the database', async () => {
  const { server, base } = await start(async () => false);
  assert.equal((await fetch(`${base}/healthz`)).status, 200);
  assert.equal((await fetch(`${base}/readyz`)).status, 503);
  server.close();
});
