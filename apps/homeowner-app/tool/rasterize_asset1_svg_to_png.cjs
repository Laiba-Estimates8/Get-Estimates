'use strict';
/* Rasterize Brand_1: SVG (vector source) -> 1152 PNG for native splash + launcher. */
const fs = require('fs');
const path = require('path');
const sharp = require('sharp');

const root = path.join(__dirname, '..');
const svgPath = path.join(root, 'assets/images/Asset_1.svg');
const pngPath = path.join(root, 'assets/images/Asset_1.png');
const backupPath = path.join(root, 'assets/images/Asset_1_png_before_svg_raster.png');

if (!fs.existsSync(svgPath)) {
  console.error('Missing', svgPath);
  process.exit(1);
}

(async () => {
  if (fs.existsSync(pngPath)) {
    try {
      fs.copyFileSync(pngPath, backupPath);
      console.log('Backed up previous PNG to', backupPath);
    } catch (e) {
      console.warn('Could not back up old PNG:', e.message);
    }
  }
  await sharp(svgPath)
      .resize(1152, 1152, {
        fit: 'contain',
        background: { r: 255, g: 255, b: 255, alpha: 1 },
      })
      .png()
      .toFile(pngPath);
  console.log('Wrote', pngPath, '(1152x1152 from Asset_1.svg)');
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
