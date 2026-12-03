definePart({
  params: {
    scan: { type: 'tag', dir: 'in', stType: 'BOOL', default: '', label: 'scan' },
    height: { type: 'tag', dir: 'in', stType: 'REAL', default: '', label: 'height' },
    divert1: { type: 'tag', dir: 'in', stType: 'BOOL', default: '', label: 'divert1' },
    divert2: { type: 'tag', dir: 'in', stType: 'BOOL', default: '', label: 'divert2' },
    blade1: { type: 'tag', dir: 'in', stType: 'BOOL', default: '', label: 'blade1' },
    blade2: { type: 'tag', dir: 'in', stType: 'BOOL', default: '', label: 'blade2' },
    blade3: { type: 'tag', dir: 'in', stType: 'BOOL', default: '', label: 'blade3' },
    "initial": {
      "type": "tag",
      "dir": "in",
      "stType": "DINT",
      "default": "",
      "label": "initial"
    },
    "truck": {
      "type": "tag",
      "dir": "in",
      "stType": "DINT",
      "default": "",
      "label": "truck"
    },
    "conveyor": {
      "type": "tag",
      "dir": "in",
      "stType": "DINT",
      "default": "",
      "label": "conveyor"
    },
    "carried": {
      "type": "tag",
      "dir": "in",
      "stType": "INT",
      "default": "",
      "label": "carried"
    },
    "small": {
      "type": "tag",
      "dir": "in",
      "stType": "DINT",
      "default": "",
      "label": "small"
    },
    "medium": {
      "type": "tag",
      "dir": "in",
      "stType": "DINT",
      "default": "",
      "label": "medium"
    },
    "large": {
      "type": "tag",
      "dir": "in",
      "stType": "DINT",
      "default": "",
      "label": "large"
    },
    "tote1": {
      "type": "tag",
      "dir": "in",
      "stType": "DINT",
      "default": "",
      "label": "tote1"
    },
    "tote2": {
      "type": "tag",
      "dir": "in",
      "stType": "DINT",
      "default": "",
      "label": "tote2"
    },
    "tote3": {
      "type": "tag",
      "dir": "in",
      "stType": "DINT",
      "default": "",
      "label": "tote3"
    },
    "stored": {
      "type": "tag",
      "dir": "in",
      "stType": "DINT",
      "default": "",
      "label": "stored"
    },
    "utilization": {
      "type": "tag",
      "dir": "in",
      "stType": "REAL",
      "default": "",
      "label": "utilization"
    },
    "speed": {
      "type": "tag",
      "dir": "in",
      "stType": "REAL",
      "default": "",
      "label": "speed"
    },
    "throughput": {
      "type": "tag",
      "dir": "in",
      "stType": "REAL",
      "default": "",
      "label": "throughput"
    },
    "dock": {
      "type": "tag",
      "dir": "in",
      "stType": "INT",
      "default": "",
      "label": "dock"
    },
    "store": {
      "type": "tag",
      "dir": "in",
      "stType": "INT",
      "default": "",
      "label": "store"
    },
    "state": {
      "type": "tag",
      "dir": "in",
      "stType": "INT",
      "default": "",
      "label": "state"
    },
    "fault": {
      "type": "tag",
      "dir": "in",
      "stType": "INT",
      "default": "",
      "label": "fault"
    },
    "exceptions": {
      "type": "tag",
      "dir": "in",
      "stType": "DINT",
      "default": "",
      "label": "exceptions"
    }
  },
  step(ctx) {
    const v = name => ctx.readNumber(ctx.params[name]);
    const pct = Math.round(v('utilization')*10)/10;
    const speed = Math.round(v('speed')*100)/100;
    const rate = Math.round(v('throughput')*10)/10;
    const state = ['IDLE','STARTING','RUNNING','STOPPING','FAULT','E-STOP'][v('state')] || 'UNKNOWN';
    ctx.display('loaded',v('initial')+' / '+v('truck'));
    ctx.display('transit',v('conveyor')+' / '+v('carried'));
    ctx.display('sorted',v('small')+' / '+v('medium')+' / '+v('large'));
    ctx.display('totes',v('tote1')+' / '+v('tote2')+' / '+v('tote3'));
    ctx.display('inventory',v('stored')+' / '+pct+'%');
    ctx.display('speed',speed+' m/s / '+rate+' per min');
    const dock = v('dock');
    const store = v('store');
    const action = (stage, pick, carry, place) =>
      stage === 0 ? 'READY' : stage < pick ? 'POSITION' :
      stage < carry ? 'PICK' : stage < place ? 'CARRY' : 'PLACE';
    const output = name => ctx.readTag(ctx.params[name]) ? '1' : '0';
    ctx.display('robots',action(dock,30,50,80)+' / '+action(store,215,230,250));
    ctx.display('scan',output('scan')+' / '+Math.round(v('height')*1000)/1000+' m');
    ctx.display('outputs',output('divert1')+output('divert2')+' / '+output('blade1')+output('blade2')+output('blade3'));
    const faultNames = {2:'SPACING', 3:'RANGE', 4:'JAM', 5:'DIVERTER', 6:'BLADE',
      7:'BIN MISSING', 8:'GRIP', 9:'MOTION', 10:'RACK OCCUPIED', 11:'LOAD',
      12:'PLACEMENT', 13:'TRACKING'};
    const fault = faultNames[v('fault')] || '-';
    ctx.display('state',state+' / '+fault+' / '+v('exceptions'));
  },
});
