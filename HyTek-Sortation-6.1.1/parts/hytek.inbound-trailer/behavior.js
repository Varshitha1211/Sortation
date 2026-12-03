const openAngle = 1.954768735;
let opening = openAngle;

definePart({
  params: {
    parkAngle: { type: 'number', default: openAngle, min: 0, max: openAngle, label: 'Parked door angle (rad)' },
    openTag: { type: 'tag', dir: 'in', stType: 'BOOL', default: '', label: 'Open rear doors' },
    readyTag: { type: 'tag', dir: 'out', stType: 'BOOL', default: '', label: 'Rear doors open' },
  },
  joints: ['doorLeft', 'doorRight'],
  step(ctx) {
    const p = ctx.params;
    const target = p.openTag ? (ctx.readTag(p.openTag) ? openAngle : 0) : p.parkAngle;
    const increment = Math.min(0.012, Math.abs(target - opening));
    opening += Math.sign(target - opening) * increment;
    ctx.joints.doorLeft = opening;
    ctx.joints.doorRight = -opening;
    ctx.writeTag(p.readyTag, opening >= openAngle - 0.01);
  },
});
