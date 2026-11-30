// Generates narration for every scene in assets/content/chapters.json with
// Google Cloud Text-to-Speech (Chirp 3 HD) and saves it under assets/audio/,
// where the app finds it offline. Each clip reads the scene text, then the
// scene's question, so children who cannot read yet hear what is asked.
//
// These are stand-ins until recorded narration exists. tool/audio/manifest.json
// marks each clip "tts" or "recorded"; a "recorded" clip is never overwritten.
//
//   cd tool/seed && npm install            (shares google-auth via firebase-admin)
//   gcloud auth application-default login   (as the studio account)
//   GOOGLE_CLOUD_QUOTA_PROJECT=kathaquest-7a252 node ../audio/generate_narration.mjs [--missing] [--dry-run]
import { existsSync } from 'node:fs';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..', '..');
const require = createRequire(join(root, 'tool', 'seed', 'package.json'));
const { applicationDefault } = require('firebase-admin/app');

const VOICES = { en: 'en-IN-Chirp3-HD-Kore', hi: 'hi-IN-Chirp3-HD-Kore', pa: 'pa-IN-Chirp3-HD-Kore' };
const LANGUAGE_CODES = { en: 'en-IN', hi: 'hi-IN', pa: 'pa-IN' };
const args = process.argv.slice(2);
const missingOnly = args.includes('--missing');
const dryRun = args.includes('--dry-run');

const credential = applicationDefault();
const manifestPath = join(here, 'manifest.json');
const manifest = existsSync(manifestPath) ? JSON.parse(await readFile(manifestPath, 'utf8')) : {};

async function synthesize(text, language) {
  const token = (await credential.getAccessToken()).access_token;
  const response = await fetch('https://texttospeech.googleapis.com/v1/text:synthesize', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
      'x-goog-user-project': process.env.GOOGLE_CLOUD_QUOTA_PROJECT ?? 'kathaquest-7a252',
    },
    body: JSON.stringify({
      input: { text },
      voice: { languageCode: LANGUAGE_CODES[language], name: VOICES[language] },
      audioConfig: { audioEncoding: 'MP3', speakingRate: 0.92 },
    }),
  });
  if (!response.ok) throw new Error(`${response.status} ${await response.text()}`);
  return Buffer.from((await response.json()).audioContent, 'base64');
}

const chapters = JSON.parse(await readFile(join(root, 'assets', 'content', 'chapters.json'), 'utf8'));
let made = 0;
for (const chapter of chapters) {
  for (const scene of chapter.scenes) {
    const question = (language) => scene.choice?.question?.[language] ?? '';
    const clips = [
      ...Object.entries(scene.audio ?? {}).map(([language, path]) => ({ language, path, text: scene.text[language] })),
      ...Object.entries(scene.audioGentle ?? {}).map(([language, path]) => ({
        language,
        path,
        text: scene.textGentle?.[language],
      })),
    ];
    for (const { language, path, text } of clips) {
      if (!text || !VOICES[language]) continue;
      if (manifest[path] === 'recorded') continue;
      const target = join(root, 'assets', path);
      if (missingOnly && manifest[path] && existsSync(target)) continue;
      const spoken = [text, question(language)].filter(Boolean).join(' ');
      console.log(`${path}  (${spoken.length} chars)`);
      if (dryRun) continue;
      await mkdir(dirname(target), { recursive: true });
      await writeFile(target, await synthesize(spoken, language));
      manifest[path] = 'tts';
      made++;
    }
  }
}
if (!dryRun) await writeFile(manifestPath, `${JSON.stringify(manifest, null, 2)}\n`);
console.log(`${made} clips made`);
