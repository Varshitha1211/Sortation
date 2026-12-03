definePart({
  params: {
    "level1Tag": {
      "type": "tag",
      "dir": "out",
      "stType": "DINT",
      "default": "",
      "label": "Level 1 bay bitmap"
    },
    "level2Tag": {
      "type": "tag",
      "dir": "out",
      "stType": "DINT",
      "default": "",
      "label": "Level 2 bay bitmap"
    },
    "level3Tag": {
      "type": "tag",
      "dir": "out",
      "stType": "DINT",
      "default": "",
      "label": "Level 3 bay bitmap"
    }
  },
  react(ctx) {
    const tags = [ctx.params.level1Tag,ctx.params.level2Tag,ctx.params.level3Tag];
    for (let level=0; level<3; level++) {
      let word = 0;
      for (let bay=0; bay<10; bay++) {
        if (ctx.zone('s'+level+'_'+bay) > 0) word |= 1 << bay;
      }
      ctx.writeNumber(tags[level],word);
    }
  },
});
