import Phaser from 'phaser';

// Loads any real art listed in public/art/manifest.json (see ART_PIPELINE.md).
// Texture key = filename without extension, e.g. "bg-library-night", "char-wren-happy".
// Anything missing falls back to the procedural placeholders, so the game always runs.
export class Boot extends Phaser.Scene {
  constructor() { super('Boot'); }
  preload() { this.load.json('art-manifest', 'art/manifest.json'); }
  create() {
    const list = this.cache.json.get('art-manifest')?.images ?? [];
    if (!list.length) return this.scene.start('Title');
    list.forEach((f) => this.load.image(f.replace(/\.[^.]+$/, ''), `art/${f}`));
    this.load.once('complete', () => this.scene.start('Title'));
    this.load.start();
  }
}
