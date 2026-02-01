class UniqueWordGraphWindow extends PApplet {
  ArrayList<Float> historyProp0 = new ArrayList<Float>();
  ArrayList<Float> historyProp1 = new ArrayList<Float>();
  int maxHistory = 350;

  UniqueWordGraphWindow() { }
  
  void updateStats(float prop0, float prop1) {
    historyProp0.add(prop0);
    historyProp1.add(prop1);
    
    if (historyProp0.size() > maxHistory) {
      historyProp0.remove(0);
      historyProp1.remove(0);
    }
    redraw();
  }

  void settings() {
    size(400, 200);
    pixelDensity(1);
  }

  void setup() {
    surface.setTitle("Disambiguation (Unique Word Usage)");
    // GraphWindow is at y=100, height 200. Separation ~50?
    // LexiconGraphWindow is at y=350 (implies gap of 50 since 100+200+50 = 350)
    // So this one should be at 350 + 200 + 50 = 600
    surface.setLocation(50, 600); 
    noLoop();
  }

  void draw() {
    background(255);
    
    // Axis
    stroke(200);
    line(50, 20, 50, height - 20);
    line(50, height - 20, width - 20, height - 20);
    
    // Labels
    fill(0);
    textAlign(RIGHT, CENTER);
    text("100%", 45, 20);
    text("0%", 45, height - 20);
    
    if (historyProp0.isEmpty()) return;
    
    // Draw Graphs
    drawHistory(historyProp0, color(200, 0, 0)); // Op 0 Red
    drawHistory(historyProp1, color(0, 150, 0)); // Op 1 Green
    
    // Legend
    float last0 = historyProp0.get(historyProp0.size()-1);
    float last1 = historyProp1.get(historyProp1.size()-1);
    
    textAlign(RIGHT, TOP);
    fill(200, 0, 0); text("Op 0 Unique: " + nf(last0*100, 1, 1) + "%", width-20, 20);
    fill(0, 150, 0); text("Op 1 Unique: " + nf(last1*100, 1, 1) + "%", width-20, 35);
  }
  
  void drawHistory(ArrayList<Float> hist, int col) {
    noFill();
    stroke(col);
    strokeWeight(1.5);
    beginShape();
    float maxVal = 1.0; 
    for (int i = 0; i < hist.size(); i++) {
        float v = hist.get(i);
        float y = map(v, 0, maxVal, height - 20, 20);
        float x = map(i, 0, maxHistory - 1, 50, width - 20);
        vertex(x, y);
    }
    endShape();
  }
}
