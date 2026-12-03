const goals = [undefined, undefined, undefined, undefined];

definePart({
  params: {
    "enableTag": {
      "type": "tag",
      "dir": "in",
      "stType": "BOOL",
      "default": "",
      "label": "Enable"
    },
    "xTag": {
      "type": "tag",
      "dir": "in",
      "stType": "REAL",
      "default": "",
      "label": "X setpoint"
    },
    "travelTag": {
      "type": "tag",
      "dir": "in",
      "stType": "REAL",
      "default": "",
      "label": "Travel setpoint"
    },
    "heightTag": {
      "type": "tag",
      "dir": "in",
      "stType": "REAL",
      "default": "",
      "label": "Height setpoint"
    },
    "reachTag": {
      "type": "tag",
      "dir": "in",
      "stType": "REAL",
      "default": "",
      "label": "Extension setpoint"
    },
    "gripTag": {
      "type": "tag",
      "dir": "in",
      "stType": "BOOL",
      "default": "",
      "label": "Vacuum command"
    },
    "arrivedTag": {
      "type": "tag",
      "dir": "out",
      "stType": "BOOL",
      "default": "",
      "label": "Axes at target"
    },
    "heldTag": {
      "type": "tag",
      "dir": "out",
      "stType": "BOOL",
      "default": "",
      "label": "Load held"
    },
    "rangeTag": {
      "type": "tag",
      "dir": "out",
      "stType": "REAL",
      "default": "",
      "label": "Tool range"
    },
    "faultTag": {
      "type": "tag",
      "dir": "out",
      "stType": "BOOL",
      "default": "",
      "label": "Drive fault"
    },
    "homeHeight": {
      "type": "number",
      "default": 1.78,
      "min": 0.1,
      "max": 4,
      "label": "Home height"
    },
    "homeX": {
      "type": "number",
      "default": 2.1,
      "min": 0,
      "max": 20,
      "label": "Home X"
    },
    "homeTravel": {
      "type": "number",
      "default": 2.55,
      "min": 0,
      "max": 13,
      "label": "Home travel"
    }
  },
  servos: ['cross','travel','lift','extension'],
  grippers: ['cup'],
  lamps: ['vacuumLamp'],
  step(ctx) {
    const p = ctx.params;
    const enabled = ctx.readTag(p.enableTag);
    const axes = [ctx.servos.cross, ctx.servos.travel, ctx.servos.lift, ctx.servos.extension];
    const targets = [ctx.readNumber(p.xTag), ctx.readNumber(p.travelTag),
                     ctx.readNumber(p.heightTag), ctx.readNumber(p.reachTag)];
    let arrived = enabled;
    let fault = false;
    for (let i = 0; i < axes.length; i++) {
      const axis = axes[i];
      const target = targets[i];
      axis.power(enabled);
      if (!enabled) {
        goals[i] = undefined;
        continue;
      }
      if (axis.state === 'errorStop') {
        fault = true;
        if (goals[i] === undefined) axis.reset();
      }
      if (target !== goals[i] && axis.moveAbsolute(target, { velocity: 5 }) > 0) goals[i] = target;
      arrived = arrived && Math.abs(axis.position - target) < 0.008 && axis.inPosition;
    }
    ctx.grips.cup = ctx.readTag(p.gripTag);
    const held = ctx.measured.grips.cup;
    ctx.lamps.vacuumLamp = held;
    const range = ctx.sense('range');
    ctx.writeTag(p.arrivedTag, arrived);
    ctx.writeTag(p.heldTag, held);
    ctx.writeTag(p.faultTag, fault);
    ctx.writeNumber(p.rangeTag, range.hit ? range.distance : 1.45);
  },
});
