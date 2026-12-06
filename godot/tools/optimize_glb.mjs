// Shrinks a Meshy character GLB for the game: keeps only the base-colour texture
// (resized, JPEG), drops normal / metal-rough maps and TANGENTs, prunes unused data.
// No Draco / Meshopt / KTX2, so Godot imports it with no extras.
//
// Usage (needs @gltf-transform/core, @gltf-transform/functions, sharp installed next to
// wherever you run it, e.g. `npm i @gltf-transform/core @gltf-transform/functions sharp`):
//   node optimize_glb.mjs <in.glb> <out.glb> [maxTextureSize=2048] [jpegQuality=92]
import { NodeIO } from '@gltf-transform/core';
import { prune, dedup } from '@gltf-transform/functions';
import sharp from 'sharp';

const [, , inPath, outPath, sizeArg, qArg] = process.argv;
if (!inPath || !outPath) { console.error('usage: node optimize_glb.mjs in.glb out.glb [size] [quality]'); process.exit(1); }
const maxSize = parseInt(sizeArg || '2048', 10);
const quality = parseInt(qArg || '92', 10);

const doc = await new NodeIO().read(inPath);
const root = doc.getRoot();

for (const mat of root.listMaterials()) {
  mat.setNormalTexture(null);
  mat.setMetallicRoughnessTexture(null);
  mat.setOcclusionTexture(null);
  mat.setEmissiveTexture(null);
  mat.setMetallicFactor(0).setRoughnessFactor(1);
}
for (const mesh of root.listMeshes())
  for (const prim of mesh.listPrimitives()) prim.setAttribute('TANGENT', null);

await doc.transform(prune(), dedup());

for (const tex of root.listTextures()) {
  const img = sharp(Buffer.from(tex.getImage())).resize(maxSize, maxSize, { fit: 'inside', withoutEnlargement: true });
  const buf = await img.flatten({ background: '#ffffff' }).jpeg({ quality, mozjpeg: true }).toBuffer();
  tex.setImage(new Uint8Array(buf)).setMimeType('image/jpeg');
}
await new NodeIO().write(outPath, doc);
console.log('wrote', outPath);
