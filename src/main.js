import Phaser from 'phaser';
import { Title } from './scenes/Title.js';
import { Hub } from './scenes/Hub.js';
import { Pick } from './scenes/Pick.js';
import { Potions } from './scenes/Potions.js';

// Logical layout is 390x844 (phone portrait). Canvas is 2x for crisp text/art on hi-dpi screens;
// every scene sets camera zoom 2 (see ui.frame).
window.__game = new Phaser.Game({
  type: Phaser.AUTO,
  parent: 'game',
  width: 780,
  height: 1688,
  backgroundColor: '#1c1626',
  scale: { mode: Phaser.Scale.FIT, autoCenter: Phaser.Scale.CENTER_BOTH },
  input: { activePointers: 2 },
  scene: [Title, Hub, Pick, Potions],
});
