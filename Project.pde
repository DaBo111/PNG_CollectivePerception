import java.util.concurrent.*;

// ===== Experiment Globals =====
boolean RUN_EXPERIMENT = true;
ArrayList<RunConfig> experimentQueue = new ArrayList<RunConfig>();
int currentRunIndex = 0;
int currentSimFrame = 0;
final int SIM_DURATION = 20000;
int totalExperimentRuns = 0;
int currentRunId = -1;
int currentChangeFrameParam = -1;
int STEPS_PER_FRAME = 1;

ExecutorService executor;
Future<?> activeTask = null;

class RunConfig {
  int mode;
  float scale;
  int changeFrame;
  int runId;
  RunConfig(int m, float s, int cf, int id) {
     mode = m; scale = s; changeFrame = cf; runId = id;
  }
}

// ===== Standard Globals =====
Environment env;
ArrayList<Agent> agents = new ArrayList<>();
boolean whiteDominant = true;
GraphWindow gw;
LexiconGraphWindow lgw;
UniqueWordGraphWindow uwgw;
PrintWriter logger;

void settings() {
  size(2300, 2300); // Set to max needed for 5x scale to be safe (50 * 20 * sqrt(5))
  pixelDensity(1);
}

void setup() {
  surface.setLocation(50, 50);
  
  if (RUN_EXPERIMENT) {
      DISPLAY_MODE = DISPLAY_NONE;
      TARGET_FPS = Float.POSITIVE_INFINITY;
      STEPS_PER_FRAME = 500; // Run 500 ticks per draw cycle for speed
      println("Starting Experiment Mode...");
  }

  if (DISPLAY_MODE != DISPLAY_ALL) {
    surface.setVisible(false);
  }

  if (TARGET_FPS == Float.POSITIVE_INFINITY) {
    frameRate(1000000); 
  } else {
    frameRate(TARGET_FPS);
  }
  
  if (RUN_EXPERIMENT) {
      initExperiment();
  } else {
      // Normal single run setup
      initSimulation();
      setupLogging();
      setupWindows();
  }
}

void initExperiment() {
   // Define experiment space
   int[] modes = {MODE_NONE, MODE_PNG, MODE_PERFECT};
   float[] scales = {1.0, 2.0, 5.0};
   int[] changeFrames = {6000, 10000, 14000};
   
   int id = 1;
   for (int m : modes) {
     for (float s : scales) {
       for (int cf : changeFrames) {
         for (int i=0; i<100; i++) {
            experimentQueue.add(new RunConfig(m, s, cf, id++));
         }
       }
     }
   }
   
   totalExperimentRuns = experimentQueue.size();
   println("Experiment Initialized: " + totalExperimentRuns + " runs in queue.");
   
   // Parallel Execution Setup
   executor = Executors.newFixedThreadPool(Runtime.getRuntime().availableProcessors());
   println("Parallel Execution Enabled: " + Runtime.getRuntime().availableProcessors() + " threads available.");
   
   // Setup Logging for Experiment
   if (LOGGING_ENABLED) {
     String path = LOG_FOLDER + "/" + LOG_FILE_NAME;
     logger = createWriter(path);
     logger.println("RunID,Mode,Scale,ChangeFrame,SimFrame,ConsensusRatio,CorrectOp,LexSize0,LexSize1,LexIntersect,UniqueProp0,UniqueProp1,EnvWhiteRatio");
   }
   
   // Launch parallel tasks
   for (RunConfig config : experimentQueue) {
       launchRun(config);
   }
}

void launchRun(RunConfig config) {
   executor.submit(new SimulationTask(config));
}

// We no longer use startNextRun / initSimulation in the main thread for experiment mode
// Define a completely self-contained Task
class SimulationTask implements Runnable {
    RunConfig config;
    Environment localEnv;
    ArrayList<Agent> localAgents;
    boolean localWhiteDominant = true;
    int localSimFrame = 0;
    
    SimulationTask(RunConfig c) {
        this.config = c;
    }
    
    public void run() {
        // Init logic copied from initSimulation but using local variables
        // Recalculate derived params locally to avoid race conditions on global constants
        int local_num_agents = int(BASE_AGENTS * config.scale * DENSITY_MULT);
        int local_grid_cols = int(BASE_COLS * sqrt(config.scale));
        int local_grid_rows = int(BASE_ROWS * sqrt(config.scale));
        float local_grid_w = local_grid_cols * CELL_SIZE;
        float local_grid_h = local_grid_rows * CELL_SIZE;

        localEnv = new Environment(local_grid_cols, local_grid_rows, CELL_SIZE, DOMINANT_RATIO);
        localAgents = new ArrayList<Agent>();
        
        int numDisruptors = int(local_num_agents * DISRUPTOR_PROPORTION);
        // Basic check (copied from global logic)
        if (!DISRUPTOR_TYPE.equals("None") && DISRUPTOR_PROPORTION > 0 && numDisruptors == 0) numDisruptors = 1;

        for (int i = 0; i < local_num_agents; i++) {
           boolean isDisruptor = i < numDisruptors;
           // Important: agents rely on global 'random' inside their constructor for heading.
           // However, inside a thread, PApplet's random might be unsafe or synchronized. 
           // Standard PApplet.random calls Math.random() under the hood in newer versions, or uses an internal Random.
           // To be safe, we should ideally use ThreadLocalRandom, but 'random()' is used deep in classes.
           // We will trust Processing's random for now or accept slight contention. 
           // BETTER: pass positions explicitly.
           float startX = (float)(Math.random() * local_grid_w);
           float startY = (float)(Math.random() * local_grid_h);
           
           Agent a = new Agent(startX, startY, isDisruptor, 0); // 0 = start frame
           localAgents.add(a);
        }
        
        // Run Simulation Loop
        for (int f = 0; f <= SIM_DURATION; f++) {
            localSimFrame = f;
            
            // Env Change Logic
            boolean envChanged = false;
            if (config.changeFrame > 0) {
               if (localSimFrame == config.changeFrame) envChanged = true;
            } else if (ENV_CHANGE_INTERVAL > 0 && localSimFrame % ENV_CHANGE_INTERVAL == 0) {
               // Note: accessing global ENV_CHANGE_INTERVAL is fine if it's final
               envChanged = true;
            }
            
            if (envChanged) {
               localWhiteDominant = !localWhiteDominant;
               float rat = DOMINANT_RATIO;
               localEnv.generate(localWhiteDominant ? rat : (1-rat));
            }
            
            // Movement + Sensing
            for (Agent a : localAgents) {
                int sensed = localEnv.sense(a.pos.x, a.pos.y);
                a.updateQualityFromSensing(sensed);
                a.move(localAgents, localSimFrame, local_grid_w, local_grid_h);
            }
            
            // Comm - Broadcast
            if (config.mode != MODE_NONE) {
              for (Agent a : localAgents) {
                // Use Math.random() to be thread safe and independent
                 if (config.mode == MODE_PNG && Math.random() < PNG_PROB) {
                    a.broadcastPNG(localAgents);
                 }
                 if (Math.random() < PCOMM_PROB) {
                    a.broadcastOpinion(localAgents, config.mode);
                 }
              }
            }
            
            // Comm - Hearing
            if (config.mode != MODE_NONE) {
               for (Agent a : localAgents) {
                  a.processInbox(localEnv, config.mode);
               }
            }
            
            // Logging 
            if (localSimFrame % 1 == 0) {
               logStats(config, f);
            }
        }
        
        // End of Run
        completedRuns.incrementAndGet();
        if (completedRuns.get() % 10 == 0) {
           String timestamp = nf(hour(), 2) + ":" + nf(minute(), 2) + ":" + nf(second(), 2);
           println("[" + timestamp + "] Completed " + completedRuns.get() + "/" + totalExperimentRuns + " runs.");
        }
    }
    
    void logStats(RunConfig config, int frame) {
        // Calculate Stats
        int correctOp = localEnv.getWhiteRatio() > 0.5 ? 1 : 0;
        int count = 0;
        for (Agent a : localAgents) {
          if (a.getOpinion() == correctOp) count++;
        }
        float currentVal = localAgents.size() > 0 ? (float)count / localAgents.size() : 0;
        
        // Lexicon Stats
        HashSet<Integer> words0 = new HashSet<Integer>();
        HashSet<Integer> words1 = new HashSet<Integer>();
        int[] bestWords0 = new int[localAgents.size()];
        int[] bestWords1 = new int[localAgents.size()];
        
        for(int i=0; i<localAgents.size(); i++) {
           Agent a = localAgents.get(i);
           int w0 = a.getBestWordNoCreate(0);
           bestWords0[i] = w0;
           if(w0 != -1) words0.add(w0);
           int w1 = a.getBestWordNoCreate(1);
           bestWords1[i] = w1;
           if(w1 != -1) words1.add(w1);
        }
        
        HashSet<Integer> intersection = new HashSet<Integer>(words0);
        intersection.retainAll(words1);
        
        int countUnique0 = 0;
        int countUnique1 = 0;
        for(int i=0; i<localAgents.size(); i++) {
             int w0 = bestWords0[i];
             if (w0 != -1 && !words1.contains(w0)) countUnique0++;
             int w1 = bestWords1[i];
             if (w1 != -1 && !words0.contains(w1)) countUnique1++;
        }
        float propUnique0 = localAgents.size() > 0 ? (float)countUnique0 / localAgents.size() : 0;
        float propUnique1 = localAgents.size() > 0 ? (float)countUnique1 / localAgents.size() : 0;
        
        // Synchronized Write
        writeLog(config.runId, config.mode, config.scale, config.changeFrame, frame, 
                 currentVal, correctOp, words0.size(), words1.size(), intersection.size(), 
                 propUnique0, propUnique1, localEnv.getWhiteRatio());
    }
}

// Thread-safe logging
java.util.concurrent.atomic.AtomicInteger completedRuns = new java.util.concurrent.atomic.AtomicInteger(0);
// Ensure writer access is thread-safe
synchronized void writeLog(int runId, int mode, float scale, int changeFrame, int simFrame, 
              float consensus, int correctOp, int lex0, int lex1, int intersect, 
              float uniq0, float uniq1, float envRatio) {
   if (logger != null) {
       logger.println(runId + "," + mode + "," + scale + "," + changeFrame + "," + 
                      simFrame + "," + consensus + "," + correctOp + "," + 
                      lex0 + "," + lex1 + "," + intersect + "," + 
                      uniq0 + "," + uniq1 + "," + envRatio);
   }               
}

void startNextRun() {
   // Legacy - unused in parallel mode
}

String getNextRunLabel() {
  return "";
}

void initSimulation() {
  env = new Environment(GRID_COLS, GRID_ROWS, CELL_SIZE, DOMINANT_RATIO);
  whiteDominant = true; 
  currentSimFrame = 0;

  int numDisruptors = int(NUM_AGENTS * DISRUPTOR_PROPORTION);
  if (!DISRUPTOR_TYPE.equals("None") && DISRUPTOR_PROPORTION > 0 && numDisruptors == 0) {
      numDisruptors = 1; 
  }

  agents.clear();
  for (int i = 0; i < NUM_AGENTS; i++) {
    boolean isDisruptor = i < numDisruptors;
    // Use GRID dimension limits
    agents.add(new Agent(random(GRID_COLS * CELL_SIZE), random(GRID_ROWS * CELL_SIZE), isDisruptor, currentSimFrame));
  }
}

void setupLogging() {
  if (LOGGING_ENABLED && logger == null) {
    String path = LOG_FOLDER + "/" + LOG_FILE_NAME;
    logger = createWriter(path);
    logger.println("Frame,ConsensusRatio,CorrectOp,LexSize0,LexSize1,LexIntersect,UniqueProp0,UniqueProp1,EnvWhiteRatio");
  }
}

void setupWindows() {
  if (DISPLAY_MODE != DISPLAY_NONE) {
    gw = new GraphWindow();
    PApplet.runSketch(new String[]{"GraphWindow"}, gw);
  
    lgw = new LexiconGraphWindow();
    PApplet.runSketch(new String[]{"LexiconGraphWindow"}, lgw);
    
    uwgw = new UniqueWordGraphWindow();
    PApplet.runSketch(new String[]{"UniqueWordGraphWindow"}, uwgw);
  }
}

void draw() {
   // In experiment mode, draw loop just keeps alive to prevent exit until done.
   if (RUN_EXPERIMENT) {
      if (completedRuns.get() >= totalExperimentRuns) {
          println("All parallel runs completed.");
          if (logger != null) { logger.flush(); logger.close(); }
          executor.shutdown();
          exit();
      }
      return;
   }
   
   // --- NORMAL (Single Threaded) DISPLAY MODE BELOW ---
  for (int step = 0; step < STEPS_PER_FRAME; step++) {
      // Logic Update
      currentSimFrame++;
      
      boolean envChanged = false;
      if (ENV_CHANGE_FRAME > 0) {
          if (currentSimFrame == ENV_CHANGE_FRAME && env != null) {
             envChanged = true;
          }
      } else if (ENV_CHANGE_INTERVAL > 0 && currentSimFrame % ENV_CHANGE_INTERVAL == 0) {
          envChanged = true;
      }
      
      if (envChanged && env != null) {
        whiteDominant = !whiteDominant;
        float rat = DOMINANT_RATIO;
        env.generate(whiteDominant ? rat : (1-rat));
      }
    
      if (agents == null) return; 
    
      // 1. Movement + sensing
      for (Agent a : agents) {
        if (a == null) continue;
        if (env != null) {
          int sensed = env.sense(a.pos.x, a.pos.y);
          a.updateQualityFromSensing(sensed);
        }
        a.move(agents, currentSimFrame, GRID_COLS * CELL_SIZE, GRID_ROWS * CELL_SIZE);
      }
    
      // 2. Communication - Broadcast
      if (COMM_MODE != MODE_NONE) {
        for (Agent a : agents) {
          if (a == null) continue;
          if (COMM_MODE == MODE_PNG && random(1) < PNG_PROB) {
            a.broadcastPNG(agents);
          } 
          if (random(1) < PCOMM_PROB) {
            a.broadcastOpinion(agents, COMM_MODE); 
          }
        }
      }
    
      // 3. Communication - Hearing
      if (COMM_MODE != MODE_NONE) {
        for (Agent a : agents) {
          if (a == null) continue;
          if (env != null) a.processInbox(env, COMM_MODE);
        }
      }

      // 5. Stats & Logging (Every 1 frames)
      if (currentSimFrame % 1 == 0 && env != null) {
          collectAndLogStats();
      }

      // Experiment Management
      /* // DISABLING OLD SINGLE THREADED LOGIC
      if (RUN_EXPERIMENT && currentSimFrame >= SIM_DURATION) {
          currentRunIndex++;
          startNextRun();
          // Reset sim frame if we want to immediately start next run within same draw loop, 
          // but for complexity reasons, let's break and let next draw loop handle it or just continue
          // If we break, we get a fresh frame for the new run.
          break; 
      } */
  }

  // Visuals - Only done once per frame
  if (DISPLAY_MODE == DISPLAY_ALL && env != null) {
     background(220);
     env.draw();
     
     for (Agent a : agents) {
      if (a != null) a.draw();
    }
    
    fill(0, 150); noStroke(); rect(5, 5, 200, 25, 5); fill(255); textSize(14); textAlign(LEFT, TOP);
    float ratio = env.getWhiteRatio();
    text("Env White Ratio: " + nf(ratio * 100, 1, 1) + "%", 15, 10);
  }
}

void collectAndLogStats() {
    int correctOp = env.getWhiteRatio() > 0.5 ? 1 : 0;
    int count = 0;
    for (Agent a : agents) {
      if (a.getOpinion() == correctOp) count++;
    }
    float currentVal = agents.size() > 0 ? (float)count / agents.size() : 0;
    
    // Update graph window if exists
    if (!RUN_EXPERIMENT && gw != null) gw.updateStats(currentVal, correctOp);

    // Lexicon Stats
    int[] bestWords0 = new int[agents.size()];
    int[] bestWords1 = new int[agents.size()];
    
    HashSet<Integer> words0 = new HashSet<Integer>();
    HashSet<Integer> words1 = new HashSet<Integer>();
    
    for (int i = 0; i < agents.size(); i++) {
        Agent a = agents.get(i);
        int w0 = a.getBestWordNoCreate(0);
        bestWords0[i] = w0;
        if (w0 != -1) words0.add(w0);
        
        int w1 = a.getBestWordNoCreate(1);
        bestWords1[i] = w1;
        if (w1 != -1) words1.add(w1);
    }
    
    HashSet<Integer> intersection = new HashSet<Integer>(words0);
    intersection.retainAll(words1);
    
    if (!RUN_EXPERIMENT && lgw != null) lgw.updateStats(words0.size(), words1.size(), intersection.size());

    // Unique Word Stats
    int countUnique0 = 0;
    int countUnique1 = 0;
    
    if (agents.size() > 0) {
         for (int i = 0; i < agents.size(); i++) {
             int w0 = bestWords0[i];
             if (w0 != -1 && !words1.contains(w0)) countUnique0++;
             
             int w1 = bestWords1[i];
             if (w1 != -1 && !words0.contains(w1)) countUnique1++;
         }
    }
    float propUnique0 = agents.size() > 0 ? (float)countUnique0 / agents.size() : 0;
    float propUnique1 = agents.size() > 0 ? (float)countUnique1 / agents.size() : 0;
    
    if (!RUN_EXPERIMENT && uwgw != null) uwgw.updateStats(propUnique0, propUnique1);
    
    // Logging
    if (logger != null) {
        float currentEnvRatio = env.getWhiteRatio();
        if (RUN_EXPERIMENT) {
           logger.println(currentRunId + "," + COMM_MODE + "," + SCALE + "," + currentChangeFrameParam + "," + 
                          currentSimFrame + "," + currentVal + "," + correctOp + "," + 
                          words0.size() + "," + words1.size() + "," + intersection.size() + "," + 
                          propUnique0 + "," + propUnique1 + "," + currentEnvRatio);
        } else {
           logger.println(frameCount + "," + currentVal + "," + correctOp + "," + 
                          words0.size() + "," + words1.size() + "," + intersection.size() + "," + 
                          propUnique0 + "," + propUnique1 + "," + currentEnvRatio);
        }
        if (frameCount % 500 == 0) logger.flush();
    }
}

void keyPressed() {
  if (key == ' ' && env != null) {
    whiteDominant = !whiteDominant;
    float rat = DOMINANT_RATIO;
    env.generate(whiteDominant ? rat : (1-rat));
  }
}

void exit() {
  if (logger != null) {
    logger.flush();
    logger.close();
  }
  super.exit();
}
