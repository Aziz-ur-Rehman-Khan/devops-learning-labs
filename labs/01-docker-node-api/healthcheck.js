// Used by the Docker HEALTHCHECK so the image needs no curl or wget.
const port = process.env.PORT ?? 3000;
fetch(`http://127.0.0.1:${port}/healthz`)
  .then((res) => process.exit(res.ok ? 0 : 1))
  .catch(() => process.exit(1));
