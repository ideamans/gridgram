/**
 * Compare `bin-<name>` with `src-<name>` in a directory (see test-binary.sh).
 * SVG: byte-identical. PNG: identical after decoding, so that a different
 * libvips build that only compresses differently does not fail the test.
 */
import { readdirSync, readFileSync } from 'fs'
import { join } from 'path'
import sharp from 'sharp'

const dir = process.argv[2]!
let failed = 0
for (const bin of readdirSync(dir).filter((f) => /^bin-.*\.(svg|png)$/.test(f))) {
  const [a, b] = [bin, bin.replace(/^bin-/, 'src-')].map((f) => readFileSync(join(dir, f)))
  if (a!.equals(b!)) continue
  if (bin.endsWith('.png')) {
    const [pa, pb] = await Promise.all([a!, b!].map((x) => sharp(x).raw().toBuffer()))
    if (pa!.equals(pb!)) continue
  }
  console.log(`DIFF ${bin}`)
  failed++
}
console.log(`  ${failed} differences`)
process.exit(failed ? 1 : 0)
