import java.util.HashSet;

class LexiconGraphWindow extends PApplet {
  // ArrayList<Agent> agentsRef; // Removed
  
  ArrayList<Integer> historyOp0 = new ArrayList<Integer>();
  ArrayList<Integer> historyOp1 = new ArrayList<Integer>();
  ArrayList<Integer> historyIntersection = new ArrayList<Integer>();
  
  int maxHistory = 350;

  LexiconGraphWindow() {  }
  
  void updateStats(int c0, int c1, int cIntersection) {
    historyOp0.add(c0);
    historyOp1.add(c1);
    historyIntersection.add(cIntersection);
    
    if (historyOp0.size() > maxHistory) {
      historyOp0.remove(0);
      historyOp1.remove(0);
      historyIntersection.remove(0);
    }
    redraw(); // Only redraw on new data
  }

  void settings() {
    size(400, 200);
    pixelDensity(1);
  }

  void setup() {
    surface.setTitle("Lexicon Diversity (Unique Words)");
    surface.setLocation(50, 350);
    noLoop(); // Render only on demand
  }

  void draw() {
    background(255);
    
    // Draw Axis lines
    stroke(200);
    line(50, 20, 50, height - 20); // Y axis
    line(50, height - 20, width - 20, height - 20); // X axis
    
    drawGraphAndLegend();
  }

  void drawGraphAndLegend() {
    if (historyOp0.isEmpty()) return;

    // Determine Scale (zooming in as values drop)
    int maxVal = 5; // minimum scale of 5
    for(Integer v : historyOp0) if(v > maxVal) maxVal = v;
    for(Integer v : historyOp1) if(v > maxVal) maxVal = v;
    
    int count0 = historyOp0.get(historyOp0.size() - 1);
    int count1 = historyOp1.get(historyOp1.size() - 1);
    int countInt = historyIntersection.get(historyIntersection.size() - 1);

    // Turn off fill for graph lines
    noFill();

    // Axis Labels
    fill(0);
    textAlign(RIGHT, CENTER);
    text(str(maxVal), 45, 20);
    text("0", 45, height - 20);

    // Legend
    textAlign(RIGHT, TOP);
    fill(200, 0, 0); text("Op 0: " + count0, width-20, 20);
    fill(0, 150, 0); text("Op 1: " + count1, width-20, 35);
    fill(0, 0, 200); text("Inter: " + countInt, width-20, 50);
    
    // Draw lines
    drawHistory(historyOp0, color(200, 0, 0), maxVal);
    drawHistory(historyOp1, color(0, 150, 0), maxVal);
    drawHistory(historyIntersection, color(0, 0, 200), maxVal);
  }
  
  void drawHistory(ArrayList<Integer> hist, int col, float maxVal) {
    noFill();
    stroke(col);
    strokeWeight(1.5);
    beginShape();
    for (int i = 0; i < hist.size(); i++) {
        float v = hist.get(i);
        float y = map(v, 0, maxVal, height - 20, 20);
        float x = map(i, 0, maxHistory - 1, 50, width - 20);
        vertex(x, y);
    }
    endShape();
  }
}
