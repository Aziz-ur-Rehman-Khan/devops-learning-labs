import express from 'express';

// buildApp takes its dependencies as arguments so tests can pass a fake repository.
export function buildApp({ notes, isReady }) {
  const app = express();
  app.use(express.json({ limit: '100kb' }));

  // Liveness: the process is up. Readiness: it can reach its database.
  app.get('/healthz', (_req, res) => res.send('ok'));
  app.get('/readyz', async (_req, res) => {
    (await isReady()) ? res.send('ready') : res.status(503).send('not ready');
  });

  app.get('/notes', async (_req, res) => res.json(await notes.list()));

  app.post('/notes', async (req, res) => {
    const text = typeof req.body?.text === 'string' ? req.body.text.trim() : '';
    if (!text) return res.status(422).json({ error: 'text is required' });
    res.status(201).json(await notes.create(text));
  });

  return app;
}
