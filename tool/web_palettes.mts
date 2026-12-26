// Makes test/data/web_palettes.txt from the web version, so the tests can check
// that both give the same colours. With Node 22.18 or newer, in this folder's
// parent:
//
//   node tool/web_palettes.mts ../squish-ui > test/data/web_palettes.txt
//
// A second number adds that many random seeds.
import path from "node:path"
import { pathToFileURL } from "node:url"

const [web, extra = "0"] = process.argv.slice(2)
const { generatePalette } = await import(
  pathToFileURL(path.resolve(web, "lib/palette.ts")).href
)

const steps = ["00", "55", "aa", "ff"]
const seeds = steps
  .flatMap((r) => steps.flatMap((g) => steps.map((b) => r + g + b)))
  .concat("ffb01f", "e0245e", "2f6bff", "1fbf8f", "8b4dff", "ff6b2c")
  .concat("777777", "58cc02")
for (let i = 0; i < Number(extra); i++) {
  const seed = Math.floor(Math.random() * 0x1000000)
  seeds.push(seed.toString(16).padStart(6, "0"))
}

const pairs: [string, string | null][] = seeds.map((seed) => [seed, null])
const few = ["000000", "ffffff", "777777", "ffb01f", "e0245e", "2f6bff", "00ff00"]
for (const seed of few) for (const second of few) pairs.push([seed, second])

const lines = [Object.keys(generatePalette("#ffb01f").light).join(" ")]
for (const [seed, second] of pairs) {
  for (const label of ["white", "auto"]) {
    const palette = generatePalette("#" + seed, label, second && "#" + second)
    for (const mode of ["light", "dark"]) {
      const colours = Object.values<string>(palette[mode])
      lines.push(
        [seed, second ?? "-", label, mode, colours.map((c) => c.slice(1)).join("")].join(" ")
      )
    }
  }
}
console.log(lines.join("\n"))
