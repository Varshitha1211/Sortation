definePart({
  params: {
    "countTag": {
      "type": "tag",
      "dir": "out",
      "stType": "DINT",
      "default": "",
      "label": "Product count"
    },
    "pickTag": {
      "type": "tag",
      "dir": "out",
      "stType": "BOOL",
      "default": "",
      "label": "Pickup position occupied"
    },
    "presentTag": {
      "type": "tag",
      "dir": "out",
      "stType": "BOOL",
      "default": "",
      "label": "Container installed"
    },
    "runTag": {
      "type": "tag",
      "dir": "in",
      "stType": "BOOL",
      "default": "",
      "label": "Enable index floor"
    }
  },
  step(ctx) {
    ctx.setSurfaceSpeed(ctx.readTag(ctx.params.runTag) ? 0.32 : 0);
    ctx.writeNumber(ctx.params.countTag, ctx.zone('contents'));
    ctx.writeTag(ctx.params.pickTag, ctx.sense('pick').hit);
    ctx.writeTag(ctx.params.presentTag, true);
  },
});
