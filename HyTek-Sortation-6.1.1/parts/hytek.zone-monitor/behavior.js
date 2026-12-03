definePart({
  params: {
    "length": {
      "type": "number",
      "default": 1,
      "min": 0.05,
      "max": 30,
      "label": "Length"
    },
    "height": {
      "type": "number",
      "default": 1,
      "min": 0.05,
      "max": 30,
      "label": "Height"
    },
    "width": {
      "type": "number",
      "default": 1,
      "min": 0.05,
      "max": 30,
      "label": "Width"
    },
    "countTag": {
      "type": "tag",
      "dir": "out",
      "stType": "DINT",
      "default": "",
      "label": "Products detected"
    }
  },
  react(ctx) {
    ctx.writeNumber(ctx.params.countTag, ctx.zone('products'));
  },
});
