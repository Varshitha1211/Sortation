const demandTags = ["xTag", "travelTag", "heightTag"];
const feedbackTags = ["xActualTag", "travelActualTag", "heightActualTag"];
const goals = [];
definePart({
  params: {
  "enableTag": {
    "type": "tag",
    "dir": "in",
    "stType": "BOOL",
    "default": "",
    "label": "Enable drives"
  },
  "xTag": {
    "type": "tag",
    "dir": "in",
    "stType": "REAL",
    "default": "",
    "label": "X command (m)"
  },
  "travelTag": {
    "type": "tag",
    "dir": "in",
    "stType": "REAL",
    "default": "",
    "label": "Z command (m)"
  },
  "heightTag": {
    "type": "tag",
    "dir": "in",
    "stType": "REAL",
    "default": "",
    "label": "Y command (m)"
  },
  "gripTag": {
    "type": "tag",
    "dir": "in",
    "stType": "BOOL",
    "default": "",
    "label": "Grip or hold"
  },
  "arrivedTag": {
    "type": "tag",
    "dir": "out",
    "stType": "BOOL",
    "default": "",
    "label": "Axes in position"
  },
  "heldTag": {
    "type": "tag",
    "dir": "out",
    "stType": "BOOL",
    "default": "",
    "label": "Load engaged"
  },
  "faultTag": {
    "type": "tag",
    "dir": "out",
    "stType": "BOOL",
    "default": "",
    "label": "Axis or interlock fault"
  },
  "xActualTag": {
    "type": "tag",
    "dir": "out",
    "stType": "REAL",
    "default": "",
    "label": "X feedback (m)"
  },
  "travelActualTag": {
    "type": "tag",
    "dir": "out",
    "stType": "REAL",
    "default": "",
    "label": "Z feedback (m)"
  },
  "heightActualTag": {
    "type": "tag",
    "dir": "out",
    "stType": "REAL",
    "default": "",
    "label": "Y feedback (m)"
  },
  "homeHeight": {
    "type": "number",
    "min": 0.7,
    "max": 4,
    "default": 3.75,
    "label": "Installed home height"
  },
  "homeX": {
    "type": "number",
    "min": 0,
    "max": 19,
    "default": 2.44,
    "label": "Installed home X"
  },
  "homeTravel": {
    "type": "number",
    "min": 0,
    "max": 13,
    "default": 2.5,
    "label": "Installed home Z"
  },
  "rangeTag": {
    "type": "tag",
    "dir": "out",
    "stType": "REAL",
    "default": "",
    "label": "Downward product range (m)"
  },
  "gripWidth": {
    "type": "number",
    "min": 0.15,
    "max": 0.44,
    "default": 0.4,
    "label": "Vacuum capture width (m)"
  }
},
  servos: ["cross", "travel", "lift"],
  grippers: ['cup'],
  lamps: ['vacuumLamp'],
  step(ctx) {
    const p = ctx.params;
    const enabled = ctx.readTag(p.enableTag);
    const axes = [ctx.servos.cross, ctx.servos.travel, ctx.servos.lift];
    const targets = demandTags.map(tag => ctx.readNumber(p[tag]));
    const limits = [[2.15,7.10],[0.62,12.22],[0.75,3.92]];
    const valid = targets.every((target, i) => target >= limits[i][0] && target <= limits[i][1]);
    const lowering = targets[2] < 1.60;
    const interlocked = lowering && axes.slice(0,2).some((axis, i) => Math.abs(axis.position - targets[i]) > 0.015);
    let arrived = enabled && valid && !interlocked;
    let fault = enabled && (!valid || interlocked);
    for (let i = 0; i < axes.length; i++) {
      const axis = axes[i];
      axis.power(enabled);
      ctx.writeNumber(p[feedbackTags[i]], axis.position);
      if (!enabled) {
        goals[i] = undefined;
        continue;
      }
      if (axis.state === 'errorStop') {
        fault = true;
        if (goals[i] === undefined) axis.reset();
      }
      if (valid && !interlocked && targets[i] !== goals[i] &&
          axis.moveAbsolute(targets[i], { velocity: 5 }) > 0) {
        goals[i] = targets[i];
      }
      arrived = arrived && axis.inPosition && Math.abs(axis.position - targets[i]) < 0.008;
    }
    ctx.grips.cup = ctx.readTag(p.gripTag);
    const held = ctx.measured.grips.cup;
    ctx.lamps.vacuumLamp = held;
    ctx.writeTag(p.arrivedTag, arrived);
    ctx.writeTag(p.heldTag, held);
    ctx.writeTag(p.faultTag, fault);
    const range = ctx.sense('range');
    ctx.writeNumber(p.rangeTag, range.hit ? range.distance : 1.45);
  },
});
