// Uploads the bundled content in assets/content/*.json to Firestore at
// content/{kind}/items/{id}. Safe to run again: documents are overwritten.
//
//   cd tool/seed && npm install
//   gcloud auth application-default login   (as the studio account)
//   GOOGLE_CLOUD_QUOTA_PROJECT=moonpip-kathaquest node seed_firestore.mjs            (all kinds)
//   GOOGLE_CLOUD_QUOTA_PROJECT=moonpip-kathaquest node seed_firestore.mjs chapters   (one kind)
//
// Chapters upload whether or not they are reviewed; release builds of the app
// only show chapters with reviewedBy and reviewedOn set.
import { readFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const KINDS = ['realms', 'chapters', 'cards'];
const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const kinds = process.argv.slice(2).filter((arg) => !arg.startsWith('--'));

initializeApp({ credential: applicationDefault(), projectId: process.env.FIREBASE_PROJECT ?? 'moonpip-kathaquest' });
const db = getFirestore();

for (const kind of kinds.length > 0 ? kinds : KINDS) {
  if (!KINDS.includes(kind)) throw new Error(`Unknown kind ${kind}. Use one of ${KINDS.join(', ')}`);
  const items = JSON.parse(await readFile(join(root, 'assets', 'content', `${kind}.json`), 'utf8'));
  const batch = db.batch();
  for (const { id, ...data } of items) {
    batch.set(db.collection('content').doc(kind).collection('items').doc(id), data);
  }
  await batch.commit();
  console.log(`${kind}: ${items.length} documents`);
}
