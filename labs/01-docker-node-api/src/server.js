import { MongoClient } from 'mongodb';
import { buildApp } from './app.js';

const port = Number(process.env.PORT ?? 3000);
const uri = process.env.MONGO_URL;
if (!uri) {
  console.error('MONGO_URL is not set');
  process.exit(1);
}

const client = new MongoClient(uri, { serverSelectionTimeoutMS: 3000 });
await client.connect();
const collection = client.db(process.env.MONGO_DB ?? 'labs').collection('notes');

const notes = {
  list: () => collection.find({}, { projection: { _id: 0 } }).sort({ createdAt: -1 }).limit(50).toArray(),
  create: async (text) => {
    const note = { text, createdAt: new Date() };
    await collection.insertOne({ ...note });
    return note;
  },
};
const isReady = () => client.db('admin').command({ ping: 1 }).then(() => true, () => false);

const server = buildApp({ notes, isReady }).listen(port, () => console.log(`listening on :${port}`));

// Close connections cleanly when Docker sends SIGTERM.
for (const signal of ['SIGTERM', 'SIGINT']) {
  process.on(signal, () => {
    console.log(`${signal} received, shutting down`);
    server.close(() => client.close().then(() => process.exit(0)));
  });
}
