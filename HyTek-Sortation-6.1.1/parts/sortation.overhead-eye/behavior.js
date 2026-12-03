definePart({
  params: {
    "presentTag": {
      "type": "tag",
      "dir": "out",
      "stType": "BOOL",
      "default": "",
      "label": "Carton detected"
    },
    "distanceTag": {
      "type": "tag",
      "dir": "out",
      "stType": "REAL",
      "default": "",
      "label": "Range (m)"
    }
  },
  react(ctx) {
    const carton = ctx.sense('beam');
    if (ctx.params.presentTag) ctx.writeTag(ctx.params.presentTag, carton.hit);
    if (ctx.params.distanceTag) ctx.writeNumber(ctx.params.distanceTag, carton.hit ? carton.distance : 0.76);
  },
});
