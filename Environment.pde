class Environment {
  int cols, rows;
  float cellSize;
  int[][] cells;
  PGraphics pg;

  Environment(int c, int r, float s, float dominant) {
    cols = c;
    rows = r;
    cellSize = s;
    cells = new int[cols][rows];
    if (DISPLAY_MODE == DISPLAY_ALL) {
      pg = createGraphics(int(cols * cellSize), int(rows * cellSize));
    }
    generate(dominant);
  }

  void generate(float dominantRatio) {
    if (True_distr) {
      int totalCells = cols * rows;
      int targetOnes = round(totalCells * dominantRatio);
      ArrayList<Integer> dist = new ArrayList<Integer>();
      for (int k = 0; k < totalCells; k++) {
        dist.add(k < targetOnes ? 1 : 0);
      }
      java.util.Collections.shuffle(dist);
      
      int idx = 0;
      for (int i = 0; i < cols; i++) {
        for (int j = 0; j < rows; j++) {
          cells[i][j] = dist.get(idx++);
        }
      }
    } else {
      for (int i = 0; i < cols; i++) {
        for (int j = 0; j < rows; j++) {
          cells[i][j] = random(1) < dominantRatio ? 1 : 0;
        }
      }
    }
    updateBuffer();
  }

  void updateBuffer() {
    if (pg == null) return;
    pg.beginDraw();
    pg.noStroke();
    for (int i = 0; i < cols; i++) {
      for (int j = 0; j < rows; j++) {
        pg.fill(cells[i][j] == 1 ? 255 : 50);
        pg.rect(i * cellSize, j * cellSize, cellSize, cellSize);
      }
    }
    pg.endDraw();
  }

  int sense(float x, float y) {
    int cx = constrain(int(x / cellSize), 0, cols - 1);
    int cy = constrain(int(y / cellSize), 0, rows - 1);
    return cells[cx][cy];
  }

  void draw() {
    if (pg != null) image(pg, 0, 0);
  }

  float getWhiteRatio() {
    int whiteCount = 0;
    for (int i = 0; i < cols; i++) {
      for (int j = 0; j < rows; j++) {
        if (cells[i][j] == 1) whiteCount++;
      }
    }
    return (float) whiteCount / (cols * rows);
  }
}
