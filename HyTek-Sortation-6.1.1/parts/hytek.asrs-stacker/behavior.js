const demandTags = ["xTag", "travelTag", "heightTag", "reachTag"];
const feedbackTags = ["xActualTag", "travelActualTag", "heightActualTag", "reachActualTag"];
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
    "min": 3.3,
    "max": 18.9,
    "default": 8.0,
    "label": "Installed home X"
  },
  "homeTravel": {
    "type": "number",
    "min": 0,
    "max": 13,
    "default": 2.5,
    "label": "Installed home Z"
  },
  "reachTag": {
    "type": "tag",
    "dir": "in",
    "stType": "REAL",
    "default": "",
    "label": "Fork extension demand (m)"
  },
  "reachActualTag": {
    "type": "tag",
    "dir": "out",
    "stType": "REAL",
    "default": "",
    "label": "Fork extension feedback (m)"
  }
},
  servos: ["cross", "travel", "lift", "extension"],
  grippers: ['forkGrip'],
  lamps: ['vacuumLamp'],
  step(ctx) {
    const p = ctx.params;
    const enabled = ctx.readTag(p.enableTag);
    const axes = [ctx.servos.cross, ctx.servos.travel, ctx.servos.lift, ctx.servos.extension];
    const targets = demandTags.map(tag => ctx.readNumber(p[tag]));
    const limits = [[3.3,18.9],[0.62,12.22],[0.75,3.92],[0,1.15]];
    const valid = targets.every((target, i) => target >= limits[i][0] && target <= limits[i][1]);
    const movingInAisle = targets.slice(0,2).some((target, i) => Math.abs(axes[i].position - target) > 0.015);
    const interlocked = movingInAisle && (axes[3].position > 0.02 || targets[3] > 0.02);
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
    ctx.grips.forkGrip = ctx.readTag(p.gripTag);
    const held = ctx.measured.grips.forkGrip;
    ctx.lamps.vacuumLamp = held;
    ctx.writeTag(p.arrivedTag, arrived);
    ctx.writeTag(p.heldTag, held);
    ctx.writeTag(p.faultTag, fault);

  },
});
