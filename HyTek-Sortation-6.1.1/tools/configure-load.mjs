import { readFile, rename, writeFile } from 'node:fs/promises'
import { resolve, dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..')
const readJson = async path => JSON.parse((await readFile(path, 'utf8')).replace(/^\uFEFF/, ''))
const scenePath = join(root, 'scene.json')
const inventoryPath = process.argv[2] ? resolve(process.argv[2]) : join(root, 'config', 'truck-load.json')
const scene = await readJson(scenePath)
const { products } = await readJson(inventoryPath)

const recipes = {
  carton: { packageId: 'oip.box' },
  cylinder: { packageId: 'hytek.cylinder', length: 0.34, width: 0.34, height: 0.37 },
  stepped: { packageId: 'hytek.stepped-parcel', length: 0.36, width: 0.35, height: 0.50 },
}

if (!Array.isArray(products)) throw new Error('Set products to a list of product recipes.')
const recipesInUse = products.map(recipe => {
  const shape = Object.hasOwn(recipes, recipe.shape) ? recipes[recipe.shape] : undefined
  if (!shape || !Number.isInteger(recipe.count) || recipe.count < 0 || recipe.count > 30) {
    throw new Error('Use carton, cylinder or stepped and a whole quantity of 0 through 30.')
  }
  const { length, width, height, packageId } = recipe.shape === 'carton'
    ? { ...recipe, ...shape }
    : shape
  const { mass, color } = recipe
  if (!(length >= 0.20 && length <= 0.37 && width >= 0.20 && width <= 0.37 &&
    height >= 0.16 && height <= 0.57 && mass >= 0.5 && mass <= 12 &&
    typeof color === 'string' && /^#[0-9a-f]{6}$/i.test(color))) {
    throw new Error('Each package needs compatible dimensions, a mass from 0.5 to 12 kg and a six-digit hex colour.')
  }
  return { ...recipe, length, width, height, packageId }
})
const count = recipesInUse.reduce((sum, recipe) => sum + recipe.count, 0)
if (count > 30) throw new Error('The truck has 30 physical slots.')

const payloads = []
const cargo = []
for (let round = 0; cargo.length < count; round++) {
  for (const recipe of recipesInUse) {
    if (recipe.count <= round) continue
    const slot = cargo.length
    const postfix = String(slot + 1).padStart(2, '0')
    const rounded = n => Number(n.toFixed(4))
    const position = [
      rounded(-2.25 + (slot % 5 - 2) * 0.44),
      rounded(0.007 + recipe.height / 2),
      rounded(-20.70 - Math.floor(slot / 5) * 0.48),
    ]
    const params = { mass: recipe.mass, color: recipe.color }
    if (recipe.shape === 'carton') {
      Object.assign(params, { length: recipe.length, width: recipe.width, height: recipe.height })
    }
    cargo.push({ id: 'hytek-load-' + postfix, type: 'part', name: 'Truck ' + postfix + ' | ' + recipe.shape,
      packageId: recipe.packageId, position, rotationY: 0, params })
    payloads.push(Number(recipe.mass).toFixed(3))
  }
}
while (payloads.length < 30) payloads.push('0.0')

// Only this tool's authored inventory is replaced. The rest of the scene is preserved.
scene.parts = scene.parts.filter(part => !/^hytek-load-\d\d$/.test(part.id))
const truck = scene.parts.findIndex(part => part.id === 'arriving-trailer')
if (truck < 0) throw new Error('The inbound trailer is missing.')
scene.parts.splice(truck + 1, 0, ...cargo)
const definitions = '(* Generated from the authored truck load. One mass per physical slot. *)\n' +
  'VAR_GLOBAL CONSTANT\n  TruckSlots : INT := ' + count +
  ';\n  SlotMass : ARRAY[0..29] OF REAL := [' + payloads.join(', ') + '];\nEND_VAR\n'

for (const [path, contents] of [[join(root, 'plc', 'var_global.st'), definitions],
                                [scenePath, JSON.stringify(scene, null, 2) + '\n']]) {
  const staging = path + '.new'
  await writeFile(staging, contents)
  await rename(staging, path)
}
console.log('Placed ' + count + ' physical products in the parked trailer.')
