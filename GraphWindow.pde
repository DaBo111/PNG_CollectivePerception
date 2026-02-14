import java.util.Collections;

class GraphWindow extends PApplet {
  // Environment envRef; // Removed dependence
  // ArrayList<Agent> agentsRef; // Removed dependence
  ArrayList<Float> history = new ArrayList<Float>();
  int maxHistory = 350;
  int correctOp = 0; // Store locally

  GraphWindow() {
    // No params needed now
  }
  
  void updateStats(float val, int correctOpinion) {
    synchronized(history) {
      history.add(val);
      if (history.size() > maxHistory) history.remove(0);
    }
    this.correctOp = correctOpinion;
    redraw(); // Only redraw when we get new data
  }

  void settings() {
    size(400, 200);
    pixelDensity(1);
  }

  void setup() {
    surface.setTitle("Consensus Ratio Stats");
    surface.setLocation(50, 100);
    noLoop(); // Render only on demand
  }

  void draw() {
    background(255);
    
    // Draw Axis lines
    stroke(200);
    line(50, 20, 50, height - 20); // Y axis
    line(50, height - 20, width - 20, height - 20); // X axis
    
    drawGraph();
  }

  void drawGraph() {
    ArrayList<Float> historyCopy;
    synchronized(history) {
      historyCopy = new ArrayList<Float>(history);
    }

    // Calc Min/Max for auto-zoom
    float minVal = 0.0;
    float maxVal = 1.0;
    if (!historyCopy.isEmpty()) {
       minVal = Collections.min(historyCopy);
       maxVal = Collections.max(historyCopy);
    }
    
    // Add padding to range
    float range = maxVal - minVal;
    if (range < 0.05) range = 0.05; // Force minimum height
    
    float yMin = max(0, minVal - range * 0.1);
    float yMax = min(1, maxVal + range * 0.1);
    
    // Draw Axis Labels (Dynamic)
    fill(0);
    textAlign(RIGHT, CENTER);
    text(nf(yMax, 1, 2), 45, 20);
    float mid = (yMin + yMax) / 2;
    text(nf(mid, 1, 2), 45, height/2);
    text(nf(yMin, 1, 2), 45, height - 20);
    
    // Draw limit lines
    stroke(240);
    if (yMin <= 0.5 && yMax >= 0.5) {
       float y05 = map(0.5, yMin, yMax, height - 20, 20);
       line(50, y05, width - 20, y05);
    }

    // Draw Graph
    noFill();
    stroke(0, 0, 255);
    strokeWeight(1.5);
    beginShape();
    for (int i = 0; i < historyCopy.size(); i++) {
      float v = historyCopy.get(i);
      // Map value (yMin-yMax) to Y position (height-20 to 20)
      float y = map(v, yMin, yMax, height - 20, 20);
      // Map index to X position (50 to width-20)
      float x = map(i, 0, maxHistory - 1, 50, width - 20);
      vertex(x, y);
    }
    endShape();

    // Current Value Text
    strokeWeight(1);
    fill(0);
    textAlign(LEFT, TOP);
    
    // Recalculate or store currentVal locally if needed, but last history item is sufficient approximation for display
    float displayVal = historyCopy.isEmpty() ? 0 : historyCopy.get(historyCopy.size()-1); 
    
    // correctOp is now an instance variable updated via updateStats, so we use 'this.correctOp'
    text("Correct Opinion ("+this.correctOp+"): " + nf(displayVal * 100, 1, 1) + "%", 60, 25);
  }
} 
    