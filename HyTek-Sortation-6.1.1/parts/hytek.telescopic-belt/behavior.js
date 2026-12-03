let command;
definePart({
  params: {
  "enableTag": {
    "type": "tag",
    "dir": "in",
    "stType": "BOOL",
    "default": "",
    "label": "Enable drives"
  },
  "runTag": {
    "type": "tag",
    "dir": "in",
    "stType": "BOOL",
    "default": "",
    "label": "Belt run"
  },
  "speedTag": {
    "type": "tag",
    "dir": "in",
    "stType": "REAL",
    "default": "",
    "label": "Belt speed (m/s)"
  },
  "positionTag": {
    "type": "tag",
    "dir": "in",
    "stType": "REAL",
    "default": "",
    "label": "Extension demand (m)"
  },
  "actualTag": {
    "type": "tag",
    "dir": "out",
    "stType": "REAL",
    "default": "",
    "label": "Extension feedback (m)"
  },
  "readyTag": {
    "type": "tag",
    "dir": "out",
    "stType": "BOOL",
    "default": "",
    "label": "Extension in position"
  },
  "loadTag": {
    "type": "tag",
    "dir": "out",
    "stType": "BOOL",
    "default": "",
    "label": "Deck load detected"
  },
  "faultTag": {
    "type": "tag",
    "dir": "out",
    "stType": "BOOL",
    "default": "",
    "label": "Drive fault"
  }
},
  servos: ['extension'],
  step(ctx) {
    const p = ctx.params;
    const axis = ctx.servos.extension;
    const enabled = ctx.readTag(p.enableTag);
    const target = ctx.readNumber(p.positionTag);
    const valid = target >= -0.45 && target <= 0;
    axis.power(enabled);
    if (!enabled) command = undefined;
    if (enabled && command === undefined && axis.state === 'errorStop') axis.reset();
    if (enabled && valid && target !== command && axis.moveAbsolute(target, { velocity: 0.60 }) > 0) {
      command = target;
    }
    const ready = enabled && valid && axis.inPosition && Math.abs(target - axis.position) < 0.008;
    const speed = ready && ctx.readTag(p.runTag) ? ctx.readNumber(p.speedTag) : 0;
    ctx.setSurfaceSpeed(speed);
    ctx.writeNumber(p.actualTag, -axis.position);
    ctx.writeTag(p.readyTag, ready);
    ctx.writeTag(p.loadTag, ctx.zone('drop') > 0);
    ctx.writeTag(p.faultTag, enabled && (!valid || axis.state === 'errorStop'));
  },
});
