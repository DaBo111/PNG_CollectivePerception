// ===== Simulation Parameters =====
// 1. Scale factor (1.0 = baseline size). Keeps density constant.
float SCALE = 1.0; 

// 2. Density multiplier (1.0 = baseline density). 
// Higher value = more agents in same space.
float DENSITY_MULT = 1.0; 

// Baseline values
final int BASE_AGENTS = 20;
final int BASE_COLS = 20;
final int BASE_ROWS = 20;

// Calculated Parameters
int NUM_AGENTS = int(BASE_AGENTS * SCALE * DENSITY_MULT);
int GRID_COLS = int(BASE_COLS * sqrt(SCALE));
int GRID_ROWS = int(BASE_ROWS * sqrt(SCALE));

float TARGET_FPS = Float.POSITIVE_INFINITY; // Use Float.POSITIVE_INFINITY for "inf" (no limit)

final boolean True_distr = true;
// Dominant ratio of the environment (ratio of white cells)
final float DOMINANT_RATIO = 0.55; 
// Interval to automatically change environment distribution (0 = no change)
int ENV_CHANGE_INTERVAL = 0;
// Frame at which environment changes (Experiment setting)
int ENV_CHANGE_FRAME = -1; 

// ===== Environment Structure =====
static final int ENV_UNIFORM    = 0; // Random/Uniform
static final int ENV_SPLIT      = 1; // Left side dominant (Vertical Split)
static final int ENV_STRIPED    = 2; // Vertical stripes dominant
static final int ENV_BLOCKS     = 3; // 2x2 Checkerboard (Off-diagonal blocks)

int ENV_STRUCTURE = ENV_UNIFORM; 

// ===== Display =====
static final int DISPLAY_ALL = 0;
static final int DISPLAY_GRAPHS_ONLY = 1;
static final int DISPLAY_NONE = 2;

int DISPLAY_MODE = DISPLAY_ALL;

// ===== Logging =====
final boolean LOGGING_ENABLED = false;
final String LOG_FOLDER = "logs";
String LOG_FILE_NAME = "simulation_data_075disrupt.csv"; // Appends timestamp if you prefer unique files

final float CELL_SIZE = 50;

// ===== Movement =====
final float MOVE_SPEED = 10.0;
final int TURN_INTERVAL = 50;

// ===== Quality Estimation =====
final float EPS_SENS = 0.0005;
final float EPS_COMM = 0.00025;
final float QUALITY_CAP = 0.55;

// ===== Naming Game =====
final float DELTA_INC = 0.001;
final float DELTA_INH = 0.0015;
final float EPS_MIN = 0.01;
final float PNG_PROB = 0.15;
final float PCOMM_PROB = 0.05;
final float CBIAS = 0.75;

// ===== Communication =====
final float COMM_RADIUS = 250;

// ===== Disruptors =====
// Define disruptor type and proportion
// Type can be: "None", "NG_disruptor", "Opinion_disruptor"
final String DISRUPTOR_TYPE = "None"; 
final float DISRUPTOR_PROPORTION = 0.0;

// Communication Modes
static final int MODE_PERFECT = 0; // Direct opinion sharing, no naming game
static final int MODE_PNG = 1;     // Probabilistic Naming Game
static final int MODE_NONE = 2;    // No communication

int COMM_MODE = MODE_PNG; // Set desired mode here
