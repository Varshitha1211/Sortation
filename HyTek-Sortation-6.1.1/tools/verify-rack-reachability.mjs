import { mkdtemp, mkdir, readFile, writeFile, cp } from 'node:fs/promises'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'
import { spawnSync } from 'node:child_process'

const checkout = process.argv[2]
if (!checkout) throw new Error('Pass the Open Industry Project checkout directory.')
const cli = resolve(checkout, 'scripts', 'test-project.mjs')
await readFile(cli)

const project = resolve(dirname(fileURLToPath(import.meta.url)), '..')
const temp = await mkdtemp(join(tmpdir(), 'hytek-rack-reach-'))
const scene = JSON.parse((await readFile(join(project, 'scene.json'), 'utf8')).replace(/^\uFEFF/, ''))
const ids = new Set(['storage-crane', 'tote-induction-control', 'induction-nest-01', 'storage-tote-01'])
for (let aisle = 1; aisle <= 4; aisle++) {
  ids.add('rack-' + aisle)
  ids.add('rack-sensor-' + aisle)
}
const parts = scene.parts.filter(part => ids.has(part.id))
if (parts.length !== ids.size) throw new Error('Rack reachability requires the standard rack and first tote nest layout.')
parts.push({
  id: 'maximum-height-carton',
  type: 'part',
  packageId: 'oip.box',
  position: [3.56, 1.207, -13.30],
  rotationY: 0,
  params: { length: 0.37, width: 0.37, height: 0.57, mass: 12, color: '#d0b08d' },
})
const packageIds = [...new Set(parts.map(part => part.packageId))]
const json = async (file, value) => writeFile(join(temp, file), JSON.stringify(value, null, 2) + '\n')

await Promise.all(['parts', 'tests', 'plc'].map(folder => mkdir(join(temp, folder))))
await Promise.all(packageIds.map(id => cp(join(project, 'parts', id), join(temp, 'parts', id), { recursive: true })))
await json('scene.json', { sceneVersion: 7, parts })
await writeFile(join(temp, 'plc', 'program.st'), [
  'VAR_INPUT',
  '  StoreEnable, StoreGrip, SecureTote : BOOL;',
  '  StoreX, StoreTravel, StoreHeight, StoreReach : REAL;',
  '  NestIndex : INT;',
  'END_VAR',
  '',
].join('\n'))

const setAt = (at, values) => Object.entries(values).map(([tag, value]) => ({ at, tag, value }))
const tests = []
for (let aisle = 0; aisle < 4; aisle++) {
  for (let level = 0; level < 3; level++) {
    for (let bay = 0; bay < 10; bay++) {
      const x = 9.44 + bay * 0.88
      const z = -12.75 + aisle * 2.8
      const shelf = 0.80 + level * 0.78
      const bitmap = 'Aisle' + (aisle + 1) + 'Level' + (level + 1)
      const name = 'Aisle ' + (aisle + 1) + ', bay ' + (bay + 1) + ', level ' + (level + 1)
      const file = 'tests/aisle' + (aisle + 1) + '-level' + (level + 1) + '-bay' + (bay + 1) + '.test.json'
      tests.push(file)
      await json(file, {
        name,
        duration: 19.2,
        inputs: [
          ...setAt(0.05, { StoreEnable: true, SecureTote: true, StoreX: 3.56, StoreTravel: 1.25, StoreHeight: 3.75, StoreReach: 0 }),
          ...setAt(2.1, { StoreHeight: 0.839 }),
          ...setAt(4, { StoreReach: 1.05 }),
          ...setAt(5.2, { StoreGrip: true }),
          ...setAt(5.8, { StoreHeight: 0.946 }),
          ...setAt(6.15, { StoreReach: 0 }),
          ...setAt(7.5, { StoreHeight: 3.75 }),
          ...setAt(9.3, { StoreX: x, StoreTravel: z + 15.6 - 1.05 }),
          ...setAt(13.5, { StoreHeight: shelf + 0.105 }),
          ...setAt(15.2, { StoreReach: 1.05 }),
          ...setAt(16.45, { StoreHeight: shelf + 0.022 }),
          ...setAt(17, { StoreGrip: false }),
          ...setAt(17.45, { StoreReach: 0 }),
        ],
        checks: [
          { tag: 'StoreHeld', at: 9, equals: true },
          { tag: 'StoreFault', always: true, equals: false },
          { tag: bitmap, at: 19, equals: 2 ** bay },
          {
            probe: { count: { zone: { min: [x - 0.33, shelf - 0.01, z - 0.32], max: [x + 0.33, shelf + 0.65, z + 0.32] } } },
            at: 19,
            equals: 2,
          },
        ],
      })
    }
  }
}
await json('project.json', {
  version: 7,
  name: 'HyTek rack address reachability',
  scene: 'scene.json',
  packages: packageIds.map(id => 'parts/' + id),
  program: ['plc/program.st'],
  tests,
  simHz: 100,
  stScanMs: 10,
})
console.log('OIP rack test project in ' + temp)
const run = spawnSync(process.execPath, [cli, temp, '--jobs', '4', '--context', '0'], { stdio: 'inherit' })
if (run.error) throw run.error
process.exitCode = run.status ?? 1
