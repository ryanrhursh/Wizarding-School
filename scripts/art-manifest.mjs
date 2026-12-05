// Lists public/art/*.png into public/art/manifest.json. Run: npm run art
import { readdirSync, writeFileSync } from 'node:fs';
const dir = new URL('../public/art/', import.meta.url);
const images = readdirSync(dir).filter((f) => /\.(png|jpe?g|webp)$/i.test(f)).sort();
writeFileSync(new URL('manifest.json', dir), JSON.stringify({ images }, null, 2) + '\n');
console.log(`manifest.json: ${images.length} image(s)`);
images.forEach((f) => console.log('  ' + f));
