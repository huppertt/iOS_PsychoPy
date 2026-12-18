/**************** 
 * Flanker *
 ****************/

import { core, data, sound, util, visual, hardware } from './lib/psychojs-2026.2.3.js';
const { PsychoJS } = core;
const { TrialHandler, MultiStairHandler } = data;
const { Scheduler } = util;
//some handy aliases as in the psychopy scripts;
const { abs, sin, cos, PI: pi, sqrt } = Math;
const { round } = util;


// store info about the experiment session:
let expName = 'Flanker';  // from the Builder filename that created this script
let expInfo = {
    'participant': '',
};
let PILOTING = util.getUrlParameters().has('__pilotToken');

// Start code blocks for 'Before Experiment'
// init psychoJS:
const psychoJS = new PsychoJS({
  debug: true
});

// open window:
psychoJS.openWindow({
  fullscr: true,
  color: new util.Color('white'),
  units: 'height',
  waitBlanking: true,
  backgroundImage: '',
  backgroundFit: 'none',
});
// schedule the experiment:
psychoJS.schedule(psychoJS.gui.DlgFromDict({
  dictionary: expInfo,
  title: expName
}));

const flowScheduler = new Scheduler(psychoJS);
const dialogCancelScheduler = new Scheduler(psychoJS);
psychoJS.scheduleCondition(function() { return (psychoJS.gui.dialogComponent.button === 'OK'); },flowScheduler, dialogCancelScheduler);

// flowScheduler gets run if the participants presses OK
flowScheduler.add(updateInfo); // add timeStamp
flowScheduler.add(experimentInit);
flowScheduler.add(trialRoutineBegin());
flowScheduler.add(trialRoutineEachFrame());
flowScheduler.add(trialRoutineEnd());
flowScheduler.add(STartRestBlockRoutineBegin());
flowScheduler.add(STartRestBlockRoutineEachFrame());
flowScheduler.add(STartRestBlockRoutineEnd());
flowScheduler.add(RestBlockRoutineBegin());
flowScheduler.add(RestBlockRoutineEachFrame());
flowScheduler.add(RestBlockRoutineEnd());
const BlockLoopLoopScheduler = new Scheduler(psychoJS);
flowScheduler.add(BlockLoopLoopBegin(BlockLoopLoopScheduler));
flowScheduler.add(BlockLoopLoopScheduler);
flowScheduler.add(BlockLoopLoopEnd);








flowScheduler.add(EndofTaskRoutineBegin());
flowScheduler.add(EndofTaskRoutineEachFrame());
flowScheduler.add(EndofTaskRoutineEnd());
flowScheduler.add(quitPsychoJS, '', true);

// quit if user presses Cancel in dialog box:
dialogCancelScheduler.add(quitPsychoJS, '', false);

psychoJS.start({
  expName: expName,
  expInfo: expInfo,
  resources: [
    // resources:
    {'name': 'task_Data/loopTemplate.xlsx', 'path': 'task_Data/loopTemplate.xlsx'},
    {'name': 'task_Data/FlankerLL.png', 'path': 'task_Data/FlankerLL.png'},
    {'name': 'task_Data/FlankerLR.png', 'path': 'task_Data/FlankerLR.png'},
    {'name': 'task_Data/FlankerRR.png', 'path': 'task_Data/FlankerRR.png'},
    {'name': 'task_Data/FlankerRL.png', 'path': 'task_Data/FlankerRL.png'},
    {'name': 'default.png', 'path': 'https://pavlovia.org/assets/default/default.png'},
  ]
});

psychoJS.experimentLogger.setLevel(core.Logger.ServerLevel.INFO);


var currentLoop;
var frameDur;
async function updateInfo() {
  currentLoop = psychoJS.experiment;  // right now there are no loops
  expInfo['date'] = util.MonotonicClock.getDateStr();  // add a simple timestamp
  expInfo['expName'] = expName;
  expInfo['psychopyVersion'] = '2026.2.3';
  expInfo['OS'] = window.navigator.platform;


  // store frame rate of monitor if we can measure it successfully
  expInfo['frameRate'] = psychoJS.window.getActualFrameRate();
  if (typeof expInfo['frameRate'] !== 'undefined')
    frameDur = 1.0 / Math.round(expInfo['frameRate']);
  else
    frameDur = 1.0 / 60.0; // couldn't get a reliable measure so guess

  // add info from the URL:
  util.addInfoFromUrl(expInfo);
  

  
  psychoJS.experiment.dataFileName = (("." + "/") + ((((("data/" + expInfo["participant"]) + "_") + expName) + "_") + expInfo["date"]));
  psychoJS.experiment.field_separator = '\t';


  return Scheduler.Event.NEXT;
}


var trialClock;
var button;
var text;
var STartRestBlockClock;
var startMuse;
var RestBlockClock;
var CrossHairRest;
var FlankerBlockStartClock;
var museBlockStart;
var FlankerClock;
var RightButton;
var image;
var LeftButton;
var museFixedDurationEvent;
var CrossHairClock;
var CrossHairText;
var FlankerBlockEndClock;
var museBlockEnd;
var EndofTaskClock;
var EndText;
var stopMuse;
var globalClock;
var routineTimer;
async function experimentInit() {
  // Initialize components for Routine "trial"
  trialClock = new util.Clock();
  button = new visual.ButtonStim({
    win: psychoJS.window,
    name: 'button',
    text: '',
    font: 'Arvo',
    pos: [0, 0],
    size: [2, 2],
    padding: null,
    anchor: 'center',
    ori: 0.0,
    units: 'norm',
    color: 'black',
    fillColor: null,
    borderColor: 'black',
    colorSpace: 'named',
    borderWidth: 1.0,
    opacity: null,
    depth: 0,
    letterHeight: 0.05,
    bold: true,
    italic: false,
  });
  button.clock = new util.Clock();
  
  text = new visual.TextStim({
    win: psychoJS.window,
    name: 'text',
    text: 'SIMPLE FLANKER TASK\n\nIn this task you will be shown a series of images of arrows.  You need to click the button on the side that the MIDDLE arrow points to and ignore the arrows on the sides. \n\nClick anywhere to continue',
    font: 'Arial',
    units: 'norm', 
    pos: [0, 0], draggable: false, height: 0.1,  wrapWidth: undefined, ori: 0.0,
    languageStyle: 'LTR',
    color: new util.Color('black'),  opacity: undefined,
    depth: -1.0 
  });
  
  // Initialize components for Routine "STartRestBlock"
  STartRestBlockClock = new util.Clock();
  // --- SBU_MUSE_Extension: Muse event-mark bridge ---
  // Forwards named start/end/fixed-duration event marks to the native
  // Muse recording thread in the SBU iOS_PsychoPy Swift app (if
  // present), with minimal latency. Falls back to a harmless console
  // log everywhere else (e.g. piloting in a normal desktop/mobile
  // browser), so it never throws.
  if (typeof window.sbuMuse === 'undefined') {
    window.sbuMuse = {
      _send: function (payload) {
        try {
          if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.museMarker) {
            // running inside the SBU iOS_PsychoPy app - forward immediately
            window.webkit.messageHandlers.museMarker.postMessage(payload);
          } else {
            // no native bridge available (e.g. desktop/offline pilot testing)
            console.debug('[SBU_MUSE_Extension] event (no native bridge):', payload);
          }
        } catch (err) {
          console.warn('[SBU_MUSE_Extension] failed to send event:', err);
        }
      },
      markStart: function (label) {
        this._send({label: String(label), kind: 'start', tPerf: performance.now()});
      },
      markEnd: function (label) {
        this._send({label: String(label), kind: 'end', tPerf: performance.now()});
      },
      markDuration: function (label, durationSeconds) {
        this._send({label: String(label), kind: 'duration', duration: Number(durationSeconds), tPerf: performance.now()});
      },
      startMuse: function () {
        this._send({label: 'StartMUSE', kind: 'startMuse', tPerf: performance.now()});
      },
      stopMuse: function () {
        this._send({label: 'StopMUSE', kind: 'stopMuse', tPerf: performance.now()});
      }
    };
  }
  startMuse = {status: PsychoJS.Status.NOT_STARTED};
  // Initialize components for Routine "RestBlock"
  RestBlockClock = new util.Clock();
  CrossHairRest = new visual.TextStim({
    win: psychoJS.window,
    name: 'CrossHairRest',
    text: '+',
    font: 'Arial',
    units: undefined, 
    pos: [0, 0], draggable: false, height: 0.2,  wrapWidth: undefined, ori: 0.0,
    languageStyle: 'LTR',
    color: new util.Color('black'),  opacity: undefined,
    depth: 0.0 
  });
  
  // Initialize components for Routine "FlankerBlockStart"
  FlankerBlockStartClock = new util.Clock();
  museBlockStart = {status: PsychoJS.Status.NOT_STARTED};
  // Initialize components for Routine "Flanker"
  FlankerClock = new util.Clock();
  RightButton = new visual.ButtonStim({
    win: psychoJS.window,
    name: 'RightButton',
    text: '>>',
    font: 'Arvo',
    pos: [0.5, (- 0.5)],
    size: [0.25, 0.25],
    padding: null,
    anchor: 'center',
    ori: 0.0,
    units: 'norm',
    color: 'black',
    fillColor: null,
    borderColor: 'black',
    colorSpace: 'named',
    borderWidth: 0.0,
    opacity: null,
    depth: 0,
    letterHeight: 0.1,
    bold: true,
    italic: false,
  });
  RightButton.clock = new util.Clock();
  
  image = new visual.ImageStim({
    win : psychoJS.window,
    name : 'image', units : 'norm', 
    image : 'default.png', mask : undefined,
    anchor : 'center',
    ori : 0.0, 
    pos : [0, 0], 
    draggable: false,
    size : [0.5, 0.5],
    color : new util.Color('white'), opacity : undefined,
    flipHoriz : false, flipVert : false,
    texRes : 128.0, interpolate : true, depth : -1.0 
  });
  LeftButton = new visual.ButtonStim({
    win: psychoJS.window,
    name: 'LeftButton',
    text: '<<',
    font: 'Arvo',
    pos: [(- 0.5), (- 0.5)],
    size: [0.25, 0.25],
    padding: null,
    anchor: 'center',
    ori: 0.0,
    units: 'norm',
    color: 'black',
    fillColor: null,
    borderColor: 'black',
    colorSpace: 'named',
    borderWidth: 0.0,
    opacity: null,
    depth: -2,
    letterHeight: 0.1,
    bold: true,
    italic: false,
  });
  LeftButton.clock = new util.Clock();
  
  museFixedDurationEvent = {status: PsychoJS.Status.NOT_STARTED};
  // Initialize components for Routine "CrossHair"
  CrossHairClock = new util.Clock();
  CrossHairText = new visual.TextStim({
    win: psychoJS.window,
    name: 'CrossHairText',
    text: '+',
    font: 'Arial',
    units: undefined, 
    pos: [0, 0], draggable: false, height: 0.05,  wrapWidth: undefined, ori: 0.0,
    languageStyle: 'LTR',
    color: new util.Color('black'),  opacity: undefined,
    depth: 0.0 
  });
  
  // Initialize components for Routine "FlankerBlockEnd"
  FlankerBlockEndClock = new util.Clock();
  museBlockEnd = {status: PsychoJS.Status.NOT_STARTED};
  // Initialize components for Routine "EndofTask"
  EndofTaskClock = new util.Clock();
  EndText = new visual.TextStim({
    win: psychoJS.window,
    name: 'EndText',
    text: 'The END',
    font: 'Arial',
    units: 'norm', 
    pos: [0, 0], draggable: false, height: 0.05,  wrapWidth: undefined, ori: 0.0,
    languageStyle: 'LTR',
    color: new util.Color('black'),  opacity: undefined,
    depth: 0.0 
  });
  
  stopMuse = {status: PsychoJS.Status.NOT_STARTED};
  // Create some handy timers
  globalClock = new util.Clock();  // to track the time since experiment started
  routineTimer = new util.CountdownTimer();  // to track time remaining of each (non-slip) routine
  
  return Scheduler.Event.NEXT;
}


var t;
var frameN;
var continueRoutine;
var routineForceEnded;
var trialMaxDurationReached;
var trialMaxDuration;
var trialComponents;
function trialRoutineBegin(snapshot) {
  return async function () {
    TrialHandler.fromSnapshot(snapshot); // ensure that .thisN vals are up to date
    
    //--- Prepare to start Routine 'trial' ---
    t = 0;
    frameN = -1;
    continueRoutine = true; // until we're told otherwise
    // keep track of whether this Routine was forcibly ended
    routineForceEnded = false;
    trialClock.reset();
    routineTimer.reset();
    trialMaxDurationReached = false;
    // update component parameters for each repeat
    // reset button to account for continued clicks & clear times on/off
    button.reset()
    psychoJS.experiment.addData('trial.started', globalClock.getTime());
    trialMaxDuration = null
    // keep track of which components have finished
    trialComponents = [];
    trialComponents.push(button);
    trialComponents.push(text);
    
    for (const thisComponent of trialComponents)
      if ('status' in thisComponent)
        thisComponent.status = PsychoJS.Status.NOT_STARTED;
    return Scheduler.Event.NEXT;
  }
}


function trialRoutineEachFrame() {
  return async function () {
    //--- Loop for each frame of Routine 'trial' ---
    // get current time
    t = trialClock.getTime();
    frameN = frameN + 1;// number of completed frames (so 0 is the first frame)
    // update/draw components on each frame
    
    // *button* updates
    if (t >= 0 && button.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      button.tStart = t;  // (not accounting for frame time here)
      button.frameNStart = frameN;  // exact frame index
      
      button.setAutoDraw(true);
    }
    
    
    // if button is active this frame...
    if (button.status === PsychoJS.Status.STARTED) {
    }
    
    if (button.status === PsychoJS.Status.STARTED) {
      // check whether button has been pressed
      if (button.isClicked) {
        if (!button.wasClicked) {
          // store time of first click
          button.timesOn.push(button.clock.getTime());
          // store time clicked until
          button.timesOff.push(button.clock.getTime());
        } else {
          // update time clicked until;
          button.timesOff[button.timesOff.length - 1] = button.clock.getTime();
        }
        if (!button.wasClicked) {
          // end routine when button is clicked
          continueRoutine = false;
          
        }
        // if button is still clicked next frame, it is not a new click
        button.wasClicked = true;
      } else {
        // if button is clicked next frame, it is a new click
        button.wasClicked = false;
      }
    } else {
      // keep clock at 0 if button hasn't started / has finished
      button.clock.reset();
      // if button is clicked next frame, it is a new click
      button.wasClicked = false;
    }
    
    // *text* updates
    if (t >= 0 && text.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      text.tStart = t;  // (not accounting for frame time here)
      text.frameNStart = frameN;  // exact frame index
      
      text.setAutoDraw(true);
    }
    
    
    // if text is active this frame...
    if (text.status === PsychoJS.Status.STARTED) {
    }
    
    // check for quit (typically the Esc key)
    if (psychoJS.experiment.experimentEnded || psychoJS.eventManager.getKeys({keyList:['escape']}).length > 0) {
      return quitPsychoJS('The [Escape] key was pressed. Goodbye!', false);
    }
    
    // check if the Routine should terminate
    if (!continueRoutine) {  // a component has requested a forced-end of Routine
      routineForceEnded = true;
      return Scheduler.Event.NEXT;
    }
    
    continueRoutine = false;  // reverts to True if at least one component still running
    for (const thisComponent of trialComponents)
      if ('status' in thisComponent && thisComponent.status !== PsychoJS.Status.FINISHED) {
        continueRoutine = true;
        break;
      }
    
    // refresh the screen if continuing
    if (continueRoutine) {
      return Scheduler.Event.FLIP_REPEAT;
    } else {
      return Scheduler.Event.NEXT;
    }
  };
}


function trialRoutineEnd(snapshot) {
  return async function () {
    //--- Ending Routine 'trial' ---
    for (const thisComponent of trialComponents) {
      if (typeof thisComponent.setAutoDraw === 'function') {
        thisComponent.setAutoDraw(false);
      }
    }
    psychoJS.experiment.addData('trial.stopped', globalClock.getTime());
    psychoJS.experiment.addData('button.numClicks', button.numClicks);
    psychoJS.experiment.addData('button.timesOn', button.timesOn);
    psychoJS.experiment.addData('button.timesOff', button.timesOff);
    // the Routine "trial" was not non-slip safe, so reset the non-slip timer
    routineTimer.reset();
    
    // Routines running outside a loop should always advance the datafile row
    if (currentLoop === psychoJS.experiment) {
      psychoJS.experiment.nextEntry(snapshot);
    }
    return Scheduler.Event.NEXT;
  }
}


var STartRestBlockMaxDurationReached;
var STartRestBlockMaxDuration;
var STartRestBlockComponents;
function STartRestBlockRoutineBegin(snapshot) {
  return async function () {
    TrialHandler.fromSnapshot(snapshot); // ensure that .thisN vals are up to date
    
    //--- Prepare to start Routine 'STartRestBlock' ---
    t = 0;
    frameN = -1;
    continueRoutine = true; // until we're told otherwise
    // keep track of whether this Routine was forcibly ended
    routineForceEnded = false;
    STartRestBlockClock.reset();
    routineTimer.reset();
    STartRestBlockMaxDurationReached = false;
    // update component parameters for each repeat
    psychoJS.experiment.addData('STartRestBlock.started', globalClock.getTime());
    STartRestBlockMaxDuration = 0.01
    // keep track of which components have finished
    STartRestBlockComponents = [];
    STartRestBlockComponents.push(startMuse);
    
    for (const thisComponent of STartRestBlockComponents)
      if ('status' in thisComponent)
        thisComponent.status = PsychoJS.Status.NOT_STARTED;
    return Scheduler.Event.NEXT;
  }
}


function STartRestBlockRoutineEachFrame() {
  return async function () {
    //--- Loop for each frame of Routine 'STartRestBlock' ---
    // get current time
    t = STartRestBlockClock.getTime();
    frameN = frameN + 1;// number of completed frames (so 0 is the first frame)
    // update/draw components on each frame
    // is it time to end the Routine? (based on local clock)
    if (t > STartRestBlockMaxDuration) {
        STartRestBlockMaxDurationReached = true
        continueRoutine = false
    }
    if (t >= 0 && startMuse.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      startMuse.tStart = t;  // (not accounting for frame time here)
      startMuse.frameNStart = frameN;  // exact frame index
      
      startMuse.status = PsychoJS.Status.STARTED;
      window.sbuMuse.startMuse();
    }
    // check for quit (typically the Esc key)
    if (psychoJS.experiment.experimentEnded || psychoJS.eventManager.getKeys({keyList:['escape']}).length > 0) {
      return quitPsychoJS('The [Escape] key was pressed. Goodbye!', false);
    }
    
    // check if the Routine should terminate
    if (!continueRoutine) {  // a component has requested a forced-end of Routine
      routineForceEnded = true;
      return Scheduler.Event.NEXT;
    }
    
    continueRoutine = false;  // reverts to True if at least one component still running
    for (const thisComponent of STartRestBlockComponents)
      if ('status' in thisComponent && thisComponent.status !== PsychoJS.Status.FINISHED) {
        continueRoutine = true;
        break;
      }
    
    // refresh the screen if continuing
    if (continueRoutine) {
      return Scheduler.Event.FLIP_REPEAT;
    } else {
      return Scheduler.Event.NEXT;
    }
  };
}


function STartRestBlockRoutineEnd(snapshot) {
  return async function () {
    //--- Ending Routine 'STartRestBlock' ---
    for (const thisComponent of STartRestBlockComponents) {
      if (typeof thisComponent.setAutoDraw === 'function') {
        thisComponent.setAutoDraw(false);
      }
    }
    psychoJS.experiment.addData('STartRestBlock.stopped', globalClock.getTime());
    // the Routine "STartRestBlock" was not non-slip safe, so reset the non-slip timer
    routineTimer.reset();
    
    // Routines running outside a loop should always advance the datafile row
    if (currentLoop === psychoJS.experiment) {
      psychoJS.experiment.nextEntry(snapshot);
    }
    return Scheduler.Event.NEXT;
  }
}


var RestBlockMaxDurationReached;
var RestBlockMaxDuration;
var RestBlockComponents;
function RestBlockRoutineBegin(snapshot) {
  return async function () {
    TrialHandler.fromSnapshot(snapshot); // ensure that .thisN vals are up to date
    
    //--- Prepare to start Routine 'RestBlock' ---
    t = 0;
    frameN = -1;
    continueRoutine = true; // until we're told otherwise
    // keep track of whether this Routine was forcibly ended
    routineForceEnded = false;
    RestBlockClock.reset(routineTimer.getTime());
    routineTimer.add(10.000000);
    RestBlockMaxDurationReached = false;
    // update component parameters for each repeat
    psychoJS.experiment.addData('RestBlock.started', globalClock.getTime());
    RestBlockMaxDuration = null
    // keep track of which components have finished
    RestBlockComponents = [];
    RestBlockComponents.push(CrossHairRest);
    
    for (const thisComponent of RestBlockComponents)
      if ('status' in thisComponent)
        thisComponent.status = PsychoJS.Status.NOT_STARTED;
    return Scheduler.Event.NEXT;
  }
}


var frameRemains;
function RestBlockRoutineEachFrame() {
  return async function () {
    //--- Loop for each frame of Routine 'RestBlock' ---
    // get current time
    t = RestBlockClock.getTime();
    frameN = frameN + 1;// number of completed frames (so 0 is the first frame)
    // update/draw components on each frame
    
    // *CrossHairRest* updates
    if (t >= 0 && CrossHairRest.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      CrossHairRest.tStart = t;  // (not accounting for frame time here)
      CrossHairRest.frameNStart = frameN;  // exact frame index
      
      CrossHairRest.setAutoDraw(true);
    }
    
    
    // if CrossHairRest is active this frame...
    if (CrossHairRest.status === PsychoJS.Status.STARTED) {
    }
    
    frameRemains = 0 + 10 - psychoJS.window.monitorFramePeriod * 0.75;// most of one frame period left
    if (CrossHairRest.status === PsychoJS.Status.STARTED && t >= frameRemains) {
      // keep track of stop time/frame for later
      CrossHairRest.tStop = t;  // not accounting for scr refresh
      CrossHairRest.frameNStop = frameN;  // exact frame index
      // update status
      CrossHairRest.status = PsychoJS.Status.FINISHED;
      CrossHairRest.setAutoDraw(false);
    }
    
    // check for quit (typically the Esc key)
    if (psychoJS.experiment.experimentEnded || psychoJS.eventManager.getKeys({keyList:['escape']}).length > 0) {
      return quitPsychoJS('The [Escape] key was pressed. Goodbye!', false);
    }
    
    // check if the Routine should terminate
    if (!continueRoutine) {  // a component has requested a forced-end of Routine
      routineForceEnded = true;
      return Scheduler.Event.NEXT;
    }
    
    continueRoutine = false;  // reverts to True if at least one component still running
    for (const thisComponent of RestBlockComponents)
      if ('status' in thisComponent && thisComponent.status !== PsychoJS.Status.FINISHED) {
        continueRoutine = true;
        break;
      }
    
    // refresh the screen if continuing
    if (continueRoutine && routineTimer.getTime() > 0) {
      return Scheduler.Event.FLIP_REPEAT;
    } else {
      return Scheduler.Event.NEXT;
    }
  };
}


function RestBlockRoutineEnd(snapshot) {
  return async function () {
    //--- Ending Routine 'RestBlock' ---
    for (const thisComponent of RestBlockComponents) {
      if (typeof thisComponent.setAutoDraw === 'function') {
        thisComponent.setAutoDraw(false);
      }
    }
    psychoJS.experiment.addData('RestBlock.stopped', globalClock.getTime());
    if (routineForceEnded) {
        routineTimer.reset();} else if (RestBlockMaxDurationReached) {
        RestBlockClock.add(RestBlockMaxDuration);
    } else {
        RestBlockClock.add(10.000000);
    }
    // Routines running outside a loop should always advance the datafile row
    if (currentLoop === psychoJS.experiment) {
      psychoJS.experiment.nextEntry(snapshot);
    }
    return Scheduler.Event.NEXT;
  }
}


var BlockLoop;
function BlockLoopLoopBegin(BlockLoopLoopScheduler, snapshot) {
  return async function() {
    TrialHandler.fromSnapshot(snapshot); // update internal variables (.thisN etc) of the loop
    
    // set up handler to look after randomisation of conditions etc
    BlockLoop = new TrialHandler({
      psychoJS: psychoJS,
      nReps: 4, method: TrialHandler.Method.SEQUENTIAL,
      extraInfo: expInfo, originPath: undefined,
      trialList: undefined,
      seed: undefined, name: 'BlockLoop'
    });
    psychoJS.experiment.addLoop(BlockLoop); // add the loop to the experiment
    currentLoop = BlockLoop;  // we're now the current loop
    
    // Schedule all the trials in the trialList:
    for (const thisBlockLoop of BlockLoop) {
      snapshot = BlockLoop.getSnapshot();
      BlockLoopLoopScheduler.add(importConditions(snapshot));
      BlockLoopLoopScheduler.add(FlankerBlockStartRoutineBegin(snapshot));
      BlockLoopLoopScheduler.add(FlankerBlockStartRoutineEachFrame());
      BlockLoopLoopScheduler.add(FlankerBlockStartRoutineEnd(snapshot));
      const trialsLoopScheduler = new Scheduler(psychoJS);
      BlockLoopLoopScheduler.add(trialsLoopBegin(trialsLoopScheduler, snapshot));
      BlockLoopLoopScheduler.add(trialsLoopScheduler);
      BlockLoopLoopScheduler.add(trialsLoopEnd);
      BlockLoopLoopScheduler.add(FlankerBlockEndRoutineBegin(snapshot));
      BlockLoopLoopScheduler.add(FlankerBlockEndRoutineEachFrame());
      BlockLoopLoopScheduler.add(FlankerBlockEndRoutineEnd(snapshot));
      BlockLoopLoopScheduler.add(RestBlockRoutineBegin(snapshot));
      BlockLoopLoopScheduler.add(RestBlockRoutineEachFrame());
      BlockLoopLoopScheduler.add(RestBlockRoutineEnd(snapshot));
      BlockLoopLoopScheduler.add(BlockLoopLoopEndIteration(BlockLoopLoopScheduler, snapshot));
    }
    
    return Scheduler.Event.NEXT;
  }
}


var trials;
function trialsLoopBegin(trialsLoopScheduler, snapshot) {
  return async function() {
    TrialHandler.fromSnapshot(snapshot); // update internal variables (.thisN etc) of the loop
    
    // set up handler to look after randomisation of conditions etc
    trials = new TrialHandler({
      psychoJS: psychoJS,
      nReps: 1, method: TrialHandler.Method.SEQUENTIAL,
      extraInfo: expInfo, originPath: undefined,
      trialList: 'task_Data/loopTemplate.xlsx',
      seed: undefined, name: 'trials'
    });
    psychoJS.experiment.addLoop(trials); // add the loop to the experiment
    currentLoop = trials;  // we're now the current loop
    
    // Schedule all the trials in the trialList:
    for (const thisTrial of trials) {
      snapshot = trials.getSnapshot();
      trialsLoopScheduler.add(importConditions(snapshot));
      trialsLoopScheduler.add(FlankerRoutineBegin(snapshot));
      trialsLoopScheduler.add(FlankerRoutineEachFrame());
      trialsLoopScheduler.add(FlankerRoutineEnd(snapshot));
      trialsLoopScheduler.add(CrossHairRoutineBegin(snapshot));
      trialsLoopScheduler.add(CrossHairRoutineEachFrame());
      trialsLoopScheduler.add(CrossHairRoutineEnd(snapshot));
      trialsLoopScheduler.add(trialsLoopEndIteration(trialsLoopScheduler, snapshot));
    }
    
    return Scheduler.Event.NEXT;
  }
}


async function trialsLoopEnd() {
  // terminate loop
  psychoJS.experiment.removeLoop(trials);
  // update the current loop from the ExperimentHandler
  if (psychoJS.experiment._unfinishedLoops.length>0)
    currentLoop = psychoJS.experiment._unfinishedLoops.at(-1);
  else
    currentLoop = psychoJS.experiment;  // so we use addData from the experiment
  return Scheduler.Event.NEXT;
}


function trialsLoopEndIteration(scheduler, snapshot) {
  // ------Prepare for next entry------
  return async function () {
    if (typeof snapshot !== 'undefined') {
      // ------Check if user ended loop early------
      if (snapshot.finished) {
        // Check for and save orphaned data
        if (psychoJS.experiment.isEntryEmpty()) {
          psychoJS.experiment.nextEntry(snapshot);
        }
        scheduler.stop();
      } else {
        psychoJS.experiment.nextEntry(snapshot);
      }
    return Scheduler.Event.NEXT;
    }
  };
}


async function BlockLoopLoopEnd() {
  // terminate loop
  psychoJS.experiment.removeLoop(BlockLoop);
  // update the current loop from the ExperimentHandler
  if (psychoJS.experiment._unfinishedLoops.length>0)
    currentLoop = psychoJS.experiment._unfinishedLoops.at(-1);
  else
    currentLoop = psychoJS.experiment;  // so we use addData from the experiment
  return Scheduler.Event.NEXT;
}


function BlockLoopLoopEndIteration(scheduler, snapshot) {
  // ------Prepare for next entry------
  return async function () {
    if (typeof snapshot !== 'undefined') {
      // ------Check if user ended loop early------
      if (snapshot.finished) {
        // Check for and save orphaned data
        if (psychoJS.experiment.isEntryEmpty()) {
          psychoJS.experiment.nextEntry(snapshot);
        }
        scheduler.stop();
      } else {
        psychoJS.experiment.nextEntry(snapshot);
      }
    return Scheduler.Event.NEXT;
    }
  };
}


var FlankerBlockStartMaxDurationReached;
var FlankerBlockStartMaxDuration;
var FlankerBlockStartComponents;
function FlankerBlockStartRoutineBegin(snapshot) {
  return async function () {
    TrialHandler.fromSnapshot(snapshot); // ensure that .thisN vals are up to date
    
    //--- Prepare to start Routine 'FlankerBlockStart' ---
    t = 0;
    frameN = -1;
    continueRoutine = true; // until we're told otherwise
    // keep track of whether this Routine was forcibly ended
    routineForceEnded = false;
    FlankerBlockStartClock.reset();
    routineTimer.reset();
    FlankerBlockStartMaxDurationReached = false;
    // update component parameters for each repeat
    psychoJS.experiment.addData('FlankerBlockStart.started', globalClock.getTime());
    FlankerBlockStartMaxDuration = 0.01
    // keep track of which components have finished
    FlankerBlockStartComponents = [];
    FlankerBlockStartComponents.push(museBlockStart);
    
    for (const thisComponent of FlankerBlockStartComponents)
      if ('status' in thisComponent)
        thisComponent.status = PsychoJS.Status.NOT_STARTED;
    return Scheduler.Event.NEXT;
  }
}


function FlankerBlockStartRoutineEachFrame() {
  return async function () {
    //--- Loop for each frame of Routine 'FlankerBlockStart' ---
    // get current time
    t = FlankerBlockStartClock.getTime();
    frameN = frameN + 1;// number of completed frames (so 0 is the first frame)
    // update/draw components on each frame
    // is it time to end the Routine? (based on local clock)
    if (t > FlankerBlockStartMaxDuration) {
        FlankerBlockStartMaxDurationReached = true
        continueRoutine = false
    }
    if (t >= 0 && museBlockStart.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      museBlockStart.tStart = t;  // (not accounting for frame time here)
      museBlockStart.frameNStart = frameN;  // exact frame index
      
      museBlockStart.status = PsychoJS.Status.STARTED;
      window.sbuMuse.markStart('Congruent');
    }
    // check for quit (typically the Esc key)
    if (psychoJS.experiment.experimentEnded || psychoJS.eventManager.getKeys({keyList:['escape']}).length > 0) {
      return quitPsychoJS('The [Escape] key was pressed. Goodbye!', false);
    }
    
    // check if the Routine should terminate
    if (!continueRoutine) {  // a component has requested a forced-end of Routine
      routineForceEnded = true;
      return Scheduler.Event.NEXT;
    }
    
    continueRoutine = false;  // reverts to True if at least one component still running
    for (const thisComponent of FlankerBlockStartComponents)
      if ('status' in thisComponent && thisComponent.status !== PsychoJS.Status.FINISHED) {
        continueRoutine = true;
        break;
      }
    
    // refresh the screen if continuing
    if (continueRoutine) {
      return Scheduler.Event.FLIP_REPEAT;
    } else {
      return Scheduler.Event.NEXT;
    }
  };
}


function FlankerBlockStartRoutineEnd(snapshot) {
  return async function () {
    //--- Ending Routine 'FlankerBlockStart' ---
    for (const thisComponent of FlankerBlockStartComponents) {
      if (typeof thisComponent.setAutoDraw === 'function') {
        thisComponent.setAutoDraw(false);
      }
    }
    psychoJS.experiment.addData('FlankerBlockStart.stopped', globalClock.getTime());
    // the Routine "FlankerBlockStart" was not non-slip safe, so reset the non-slip timer
    routineTimer.reset();
    
    // Routines running outside a loop should always advance the datafile row
    if (currentLoop === psychoJS.experiment) {
      psychoJS.experiment.nextEntry(snapshot);
    }
    return Scheduler.Event.NEXT;
  }
}


var FlankerMaxDurationReached;
var FlankerMaxDuration;
var FlankerComponents;
function FlankerRoutineBegin(snapshot) {
  return async function () {
    TrialHandler.fromSnapshot(snapshot); // ensure that .thisN vals are up to date
    
    //--- Prepare to start Routine 'Flanker' ---
    t = 0;
    frameN = -1;
    continueRoutine = true; // until we're told otherwise
    // keep track of whether this Routine was forcibly ended
    routineForceEnded = false;
    FlankerClock.reset();
    routineTimer.reset();
    FlankerMaxDurationReached = false;
    // update component parameters for each repeat
    // reset RightButton to account for continued clicks & clear times on/off
    RightButton.reset()
    image.setImage(FlankerImage);
    // reset LeftButton to account for continued clicks & clear times on/off
    LeftButton.reset()
    psychoJS.experiment.addData('Flanker.started', globalClock.getTime());
    FlankerMaxDuration = 2
    // keep track of which components have finished
    FlankerComponents = [];
    FlankerComponents.push(RightButton);
    FlankerComponents.push(image);
    FlankerComponents.push(LeftButton);
    FlankerComponents.push(museFixedDurationEvent);
    
    for (const thisComponent of FlankerComponents)
      if ('status' in thisComponent)
        thisComponent.status = PsychoJS.Status.NOT_STARTED;
    return Scheduler.Event.NEXT;
  }
}


function FlankerRoutineEachFrame() {
  return async function () {
    //--- Loop for each frame of Routine 'Flanker' ---
    // get current time
    t = FlankerClock.getTime();
    frameN = frameN + 1;// number of completed frames (so 0 is the first frame)
    // update/draw components on each frame
    // is it time to end the Routine? (based on local clock)
    if (t > FlankerMaxDuration) {
        FlankerMaxDurationReached = true
        continueRoutine = false
    }
    
    // *RightButton* updates
    if (t >= 0 && RightButton.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      RightButton.tStart = t;  // (not accounting for frame time here)
      RightButton.frameNStart = frameN;  // exact frame index
      
      RightButton.setAutoDraw(true);
    }
    
    
    // if RightButton is active this frame...
    if (RightButton.status === PsychoJS.Status.STARTED) {
    }
    
    if (RightButton.status === PsychoJS.Status.STARTED) {
      // check whether RightButton has been pressed
      if (RightButton.isClicked) {
        if (!RightButton.wasClicked) {
          // store time of first click
          RightButton.timesOn.push(RightButton.clock.getTime());
          // store time clicked until
          RightButton.timesOff.push(RightButton.clock.getTime());
        } else {
          // update time clicked until;
          RightButton.timesOff[RightButton.timesOff.length - 1] = RightButton.clock.getTime();
        }
        if (!RightButton.wasClicked) {
          // end routine when RightButton is clicked
          continueRoutine = false;
          
        }
        // if RightButton is still clicked next frame, it is not a new click
        RightButton.wasClicked = true;
      } else {
        // if RightButton is clicked next frame, it is a new click
        RightButton.wasClicked = false;
      }
    } else {
      // keep clock at 0 if RightButton hasn't started / has finished
      RightButton.clock.reset();
      // if RightButton is clicked next frame, it is a new click
      RightButton.wasClicked = false;
    }
    
    // *image* updates
    if (t >= 0 && image.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      image.tStart = t;  // (not accounting for frame time here)
      image.frameNStart = frameN;  // exact frame index
      
      image.setAutoDraw(true);
    }
    
    
    // if image is active this frame...
    if (image.status === PsychoJS.Status.STARTED) {
    }
    
    
    // *LeftButton* updates
    if (t >= 0 && LeftButton.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      LeftButton.tStart = t;  // (not accounting for frame time here)
      LeftButton.frameNStart = frameN;  // exact frame index
      
      LeftButton.setAutoDraw(true);
    }
    
    
    // if LeftButton is active this frame...
    if (LeftButton.status === PsychoJS.Status.STARTED) {
    }
    
    if (LeftButton.status === PsychoJS.Status.STARTED) {
      // check whether LeftButton has been pressed
      if (LeftButton.isClicked) {
        if (!LeftButton.wasClicked) {
          // store time of first click
          LeftButton.timesOn.push(LeftButton.clock.getTime());
          // store time clicked until
          LeftButton.timesOff.push(LeftButton.clock.getTime());
        } else {
          // update time clicked until;
          LeftButton.timesOff[LeftButton.timesOff.length - 1] = LeftButton.clock.getTime();
        }
        if (!LeftButton.wasClicked) {
          // end routine when LeftButton is clicked
          continueRoutine = false;
          
        }
        // if LeftButton is still clicked next frame, it is not a new click
        LeftButton.wasClicked = true;
      } else {
        // if LeftButton is clicked next frame, it is a new click
        LeftButton.wasClicked = false;
      }
    } else {
      // keep clock at 0 if LeftButton hasn't started / has finished
      LeftButton.clock.reset();
      // if LeftButton is clicked next frame, it is a new click
      LeftButton.wasClicked = false;
    }
    if (t >= 0 && museFixedDurationEvent.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      museFixedDurationEvent.tStart = t;  // (not accounting for frame time here)
      museFixedDurationEvent.frameNStart = frameN;  // exact frame index
      
      museFixedDurationEvent.status = PsychoJS.Status.STARTED;
      window.sbuMuse.markDuration('Incongruent', 1.0);
    }
    // check for quit (typically the Esc key)
    if (psychoJS.experiment.experimentEnded || psychoJS.eventManager.getKeys({keyList:['escape']}).length > 0) {
      return quitPsychoJS('The [Escape] key was pressed. Goodbye!', false);
    }
    
    // check if the Routine should terminate
    if (!continueRoutine) {  // a component has requested a forced-end of Routine
      routineForceEnded = true;
      return Scheduler.Event.NEXT;
    }
    
    continueRoutine = false;  // reverts to True if at least one component still running
    for (const thisComponent of FlankerComponents)
      if ('status' in thisComponent && thisComponent.status !== PsychoJS.Status.FINISHED) {
        continueRoutine = true;
        break;
      }
    
    // refresh the screen if continuing
    if (continueRoutine) {
      return Scheduler.Event.FLIP_REPEAT;
    } else {
      return Scheduler.Event.NEXT;
    }
  };
}


function FlankerRoutineEnd(snapshot) {
  return async function () {
    //--- Ending Routine 'Flanker' ---
    for (const thisComponent of FlankerComponents) {
      if (typeof thisComponent.setAutoDraw === 'function') {
        thisComponent.setAutoDraw(false);
      }
    }
    psychoJS.experiment.addData('Flanker.stopped', globalClock.getTime());
    psychoJS.experiment.addData('RightButton.numClicks', RightButton.numClicks);
    psychoJS.experiment.addData('RightButton.timesOn', RightButton.timesOn);
    psychoJS.experiment.addData('RightButton.timesOff', RightButton.timesOff);
    psychoJS.experiment.addData('LeftButton.numClicks', LeftButton.numClicks);
    psychoJS.experiment.addData('LeftButton.timesOn', LeftButton.timesOn);
    psychoJS.experiment.addData('LeftButton.timesOff', LeftButton.timesOff);
    // the Routine "Flanker" was not non-slip safe, so reset the non-slip timer
    routineTimer.reset();
    
    // Routines running outside a loop should always advance the datafile row
    if (currentLoop === psychoJS.experiment) {
      psychoJS.experiment.nextEntry(snapshot);
    }
    return Scheduler.Event.NEXT;
  }
}


var CrossHairMaxDurationReached;
var CrossHairMaxDuration;
var CrossHairComponents;
function CrossHairRoutineBegin(snapshot) {
  return async function () {
    TrialHandler.fromSnapshot(snapshot); // ensure that .thisN vals are up to date
    
    //--- Prepare to start Routine 'CrossHair' ---
    t = 0;
    frameN = -1;
    continueRoutine = true; // until we're told otherwise
    // keep track of whether this Routine was forcibly ended
    routineForceEnded = false;
    CrossHairClock.reset(routineTimer.getTime());
    routineTimer.add(0.200000);
    CrossHairMaxDurationReached = false;
    // update component parameters for each repeat
    psychoJS.experiment.addData('CrossHair.started', globalClock.getTime());
    CrossHairMaxDuration = null
    // keep track of which components have finished
    CrossHairComponents = [];
    CrossHairComponents.push(CrossHairText);
    
    for (const thisComponent of CrossHairComponents)
      if ('status' in thisComponent)
        thisComponent.status = PsychoJS.Status.NOT_STARTED;
    return Scheduler.Event.NEXT;
  }
}


function CrossHairRoutineEachFrame() {
  return async function () {
    //--- Loop for each frame of Routine 'CrossHair' ---
    // get current time
    t = CrossHairClock.getTime();
    frameN = frameN + 1;// number of completed frames (so 0 is the first frame)
    // update/draw components on each frame
    
    // *CrossHairText* updates
    if (t >= 0 && CrossHairText.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      CrossHairText.tStart = t;  // (not accounting for frame time here)
      CrossHairText.frameNStart = frameN;  // exact frame index
      
      CrossHairText.setAutoDraw(true);
    }
    
    
    // if CrossHairText is active this frame...
    if (CrossHairText.status === PsychoJS.Status.STARTED) {
    }
    
    frameRemains = 0 + 0.2 - psychoJS.window.monitorFramePeriod * 0.75;// most of one frame period left
    if (CrossHairText.status === PsychoJS.Status.STARTED && t >= frameRemains) {
      // keep track of stop time/frame for later
      CrossHairText.tStop = t;  // not accounting for scr refresh
      CrossHairText.frameNStop = frameN;  // exact frame index
      // update status
      CrossHairText.status = PsychoJS.Status.FINISHED;
      CrossHairText.setAutoDraw(false);
    }
    
    // check for quit (typically the Esc key)
    if (psychoJS.experiment.experimentEnded || psychoJS.eventManager.getKeys({keyList:['escape']}).length > 0) {
      return quitPsychoJS('The [Escape] key was pressed. Goodbye!', false);
    }
    
    // check if the Routine should terminate
    if (!continueRoutine) {  // a component has requested a forced-end of Routine
      routineForceEnded = true;
      return Scheduler.Event.NEXT;
    }
    
    continueRoutine = false;  // reverts to True if at least one component still running
    for (const thisComponent of CrossHairComponents)
      if ('status' in thisComponent && thisComponent.status !== PsychoJS.Status.FINISHED) {
        continueRoutine = true;
        break;
      }
    
    // refresh the screen if continuing
    if (continueRoutine && routineTimer.getTime() > 0) {
      return Scheduler.Event.FLIP_REPEAT;
    } else {
      return Scheduler.Event.NEXT;
    }
  };
}


function CrossHairRoutineEnd(snapshot) {
  return async function () {
    //--- Ending Routine 'CrossHair' ---
    for (const thisComponent of CrossHairComponents) {
      if (typeof thisComponent.setAutoDraw === 'function') {
        thisComponent.setAutoDraw(false);
      }
    }
    psychoJS.experiment.addData('CrossHair.stopped', globalClock.getTime());
    if (routineForceEnded) {
        routineTimer.reset();} else if (CrossHairMaxDurationReached) {
        CrossHairClock.add(CrossHairMaxDuration);
    } else {
        CrossHairClock.add(0.200000);
    }
    // Routines running outside a loop should always advance the datafile row
    if (currentLoop === psychoJS.experiment) {
      psychoJS.experiment.nextEntry(snapshot);
    }
    return Scheduler.Event.NEXT;
  }
}


var FlankerBlockEndMaxDurationReached;
var FlankerBlockEndMaxDuration;
var FlankerBlockEndComponents;
function FlankerBlockEndRoutineBegin(snapshot) {
  return async function () {
    TrialHandler.fromSnapshot(snapshot); // ensure that .thisN vals are up to date
    
    //--- Prepare to start Routine 'FlankerBlockEnd' ---
    t = 0;
    frameN = -1;
    continueRoutine = true; // until we're told otherwise
    // keep track of whether this Routine was forcibly ended
    routineForceEnded = false;
    FlankerBlockEndClock.reset();
    routineTimer.reset();
    FlankerBlockEndMaxDurationReached = false;
    // update component parameters for each repeat
    psychoJS.experiment.addData('FlankerBlockEnd.started', globalClock.getTime());
    FlankerBlockEndMaxDuration = 0.01
    // keep track of which components have finished
    FlankerBlockEndComponents = [];
    FlankerBlockEndComponents.push(museBlockEnd);
    
    for (const thisComponent of FlankerBlockEndComponents)
      if ('status' in thisComponent)
        thisComponent.status = PsychoJS.Status.NOT_STARTED;
    return Scheduler.Event.NEXT;
  }
}


function FlankerBlockEndRoutineEachFrame() {
  return async function () {
    //--- Loop for each frame of Routine 'FlankerBlockEnd' ---
    // get current time
    t = FlankerBlockEndClock.getTime();
    frameN = frameN + 1;// number of completed frames (so 0 is the first frame)
    // update/draw components on each frame
    // is it time to end the Routine? (based on local clock)
    if (t > FlankerBlockEndMaxDuration) {
        FlankerBlockEndMaxDurationReached = true
        continueRoutine = false
    }
    if (t >= 0 && museBlockEnd.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      museBlockEnd.tStart = t;  // (not accounting for frame time here)
      museBlockEnd.frameNStart = frameN;  // exact frame index
      
      museBlockEnd.status = PsychoJS.Status.STARTED;
      window.sbuMuse.markEnd('Congruent');
    }
    // check for quit (typically the Esc key)
    if (psychoJS.experiment.experimentEnded || psychoJS.eventManager.getKeys({keyList:['escape']}).length > 0) {
      return quitPsychoJS('The [Escape] key was pressed. Goodbye!', false);
    }
    
    // check if the Routine should terminate
    if (!continueRoutine) {  // a component has requested a forced-end of Routine
      routineForceEnded = true;
      return Scheduler.Event.NEXT;
    }
    
    continueRoutine = false;  // reverts to True if at least one component still running
    for (const thisComponent of FlankerBlockEndComponents)
      if ('status' in thisComponent && thisComponent.status !== PsychoJS.Status.FINISHED) {
        continueRoutine = true;
        break;
      }
    
    // refresh the screen if continuing
    if (continueRoutine) {
      return Scheduler.Event.FLIP_REPEAT;
    } else {
      return Scheduler.Event.NEXT;
    }
  };
}


function FlankerBlockEndRoutineEnd(snapshot) {
  return async function () {
    //--- Ending Routine 'FlankerBlockEnd' ---
    for (const thisComponent of FlankerBlockEndComponents) {
      if (typeof thisComponent.setAutoDraw === 'function') {
        thisComponent.setAutoDraw(false);
      }
    }
    psychoJS.experiment.addData('FlankerBlockEnd.stopped', globalClock.getTime());
    // the Routine "FlankerBlockEnd" was not non-slip safe, so reset the non-slip timer
    routineTimer.reset();
    
    // Routines running outside a loop should always advance the datafile row
    if (currentLoop === psychoJS.experiment) {
      psychoJS.experiment.nextEntry(snapshot);
    }
    return Scheduler.Event.NEXT;
  }
}


var EndofTaskMaxDurationReached;
var EndofTaskMaxDuration;
var EndofTaskComponents;
function EndofTaskRoutineBegin(snapshot) {
  return async function () {
    TrialHandler.fromSnapshot(snapshot); // ensure that .thisN vals are up to date
    
    //--- Prepare to start Routine 'EndofTask' ---
    t = 0;
    frameN = -1;
    continueRoutine = true; // until we're told otherwise
    // keep track of whether this Routine was forcibly ended
    routineForceEnded = false;
    EndofTaskClock.reset();
    routineTimer.reset();
    EndofTaskMaxDurationReached = false;
    // update component parameters for each repeat
    psychoJS.experiment.addData('EndofTask.started', globalClock.getTime());
    EndofTaskMaxDuration = 2
    // keep track of which components have finished
    EndofTaskComponents = [];
    EndofTaskComponents.push(EndText);
    EndofTaskComponents.push(stopMuse);
    
    for (const thisComponent of EndofTaskComponents)
      if ('status' in thisComponent)
        thisComponent.status = PsychoJS.Status.NOT_STARTED;
    return Scheduler.Event.NEXT;
  }
}


function EndofTaskRoutineEachFrame() {
  return async function () {
    //--- Loop for each frame of Routine 'EndofTask' ---
    // get current time
    t = EndofTaskClock.getTime();
    frameN = frameN + 1;// number of completed frames (so 0 is the first frame)
    // update/draw components on each frame
    // is it time to end the Routine? (based on local clock)
    if (t > EndofTaskMaxDuration) {
        EndofTaskMaxDurationReached = true
        continueRoutine = false
    }
    
    // *EndText* updates
    if (t >= 0 && EndText.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      EndText.tStart = t;  // (not accounting for frame time here)
      EndText.frameNStart = frameN;  // exact frame index
      
      EndText.setAutoDraw(true);
    }
    
    
    // if EndText is active this frame...
    if (EndText.status === PsychoJS.Status.STARTED) {
    }
    
    frameRemains = 0 + 3 - psychoJS.window.monitorFramePeriod * 0.75;// most of one frame period left
    if (EndText.status === PsychoJS.Status.STARTED && t >= frameRemains) {
      // keep track of stop time/frame for later
      EndText.tStop = t;  // not accounting for scr refresh
      EndText.frameNStop = frameN;  // exact frame index
      // update status
      EndText.status = PsychoJS.Status.FINISHED;
      EndText.setAutoDraw(false);
    }
    
    if (t >= 0 && stopMuse.status === PsychoJS.Status.NOT_STARTED) {
      // keep track of start time/frame for later
      stopMuse.tStart = t;  // (not accounting for frame time here)
      stopMuse.frameNStart = frameN;  // exact frame index
      
      stopMuse.status = PsychoJS.Status.STARTED;
      window.sbuMuse.stopMuse();
    }
    // check for quit (typically the Esc key)
    if (psychoJS.experiment.experimentEnded || psychoJS.eventManager.getKeys({keyList:['escape']}).length > 0) {
      return quitPsychoJS('The [Escape] key was pressed. Goodbye!', false);
    }
    
    // check if the Routine should terminate
    if (!continueRoutine) {  // a component has requested a forced-end of Routine
      routineForceEnded = true;
      return Scheduler.Event.NEXT;
    }
    
    continueRoutine = false;  // reverts to True if at least one component still running
    for (const thisComponent of EndofTaskComponents)
      if ('status' in thisComponent && thisComponent.status !== PsychoJS.Status.FINISHED) {
        continueRoutine = true;
        break;
      }
    
    // refresh the screen if continuing
    if (continueRoutine) {
      return Scheduler.Event.FLIP_REPEAT;
    } else {
      return Scheduler.Event.NEXT;
    }
  };
}


function EndofTaskRoutineEnd(snapshot) {
  return async function () {
    //--- Ending Routine 'EndofTask' ---
    for (const thisComponent of EndofTaskComponents) {
      if (typeof thisComponent.setAutoDraw === 'function') {
        thisComponent.setAutoDraw(false);
      }
    }
    psychoJS.experiment.addData('EndofTask.stopped', globalClock.getTime());
    // the Routine "EndofTask" was not non-slip safe, so reset the non-slip timer
    routineTimer.reset();
    
    // Routines running outside a loop should always advance the datafile row
    if (currentLoop === psychoJS.experiment) {
      psychoJS.experiment.nextEntry(snapshot);
    }
    return Scheduler.Event.NEXT;
  }
}


function importConditions(currentLoop) {
  return async function () {
    psychoJS.importAttributes(currentLoop.getCurrentTrial());
    return Scheduler.Event.NEXT;
    };
}


async function quitPsychoJS(message, isCompleted) {
  // Check for and save orphaned data
  if (psychoJS.experiment.isEntryEmpty()) {
    psychoJS.experiment.nextEntry();
  }
  psychoJS.window.close();
  psychoJS.quit({message: message, isCompleted: isCompleted});
  
  return Scheduler.Event.QUIT;
}
