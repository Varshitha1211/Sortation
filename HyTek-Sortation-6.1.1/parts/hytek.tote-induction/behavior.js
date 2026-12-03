definePart({
  params: {
    selectTag: { type: 'tag', dir: 'in', stType: 'INT', default: '', label: 'Selected nest' },
    joinTag: { type: 'tag', dir: 'in', stType: 'BOOL', default: '', label: 'Secure loaded tote' },
    readyTag: { type: 'tag', dir: 'out', stType: 'BOOL', default: '', label: 'Loaded tote at nest' },
  },
  step(ctx) {
    const p = ctx.params;
    const selected = ctx.readNumber(p.selectTag);
    const tote = 'tote' + selected;
    const loaded = selected >= 0 && selected < 30 && ctx.zone(tote) === 1 &&
      ctx.zone('parcel' + selected) === 1;
    ctx.writeTag(p.readyTag, loaded);
    if (loaded && ctx.readTag(p.joinTag)) ctx.join(tote);
  },
});
