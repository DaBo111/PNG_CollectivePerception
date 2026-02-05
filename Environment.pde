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
      
      // 1. Create pool of values
      int[] valPool = new int[totalCells];
      for(int k=0; k<totalCells; k++) {
         valPool[k] = (k < targetOnes) ? 1 : 0;
      }
      
      if (ENV_STRUCTURE == ENV_UNIFORM) {
         // Fisher-Yates shuffle
         for (int i = totalCells - 1; i > 0; i--) {
            int index = int(random(i + 1));
            // Swap
            int a = valPool[index];
            valPool[index] = valPool[i];
            valPool[i] = a;
        }
      }
      
      // 2. Assign to grid
      if (ENV_STRUCTURE == ENV_UNIFORM || ENV_STRUCTURE == ENV_SPLIT) {
           // Linear fill (Col by Col)
           int idx = 0;
           for (int i = 0; i < cols; i++) {
            for (int j = 0; j < rows; j++) {
              cells[i][j] = valPool[idx++];
            }
           }
      } else if (ENV_STRUCTURE == ENV_STRIPED) {
           ArrayList<PVector> coords = new ArrayList<PVector>();
           // Add even columns first
           for (int i = 0; i < cols; i+=2) {
               for (int j = 0; j < rows; j++) coords.add(new PVector(i, j));
           }
           // Add odd columns
           for (int i = 1; i < cols; i+=2) {
               for (int j = 0; j < rows; j++) coords.add(new PVector(i, j));
           }
           
           for(int k=0; k<totalCells; k++) {
               PVector p = coords.get(k);
               cells[int(p.x)][int(p.y)] = valPool[k];
           }
      } else if (ENV_STRUCTURE == ENV_BLOCKS) {
           ArrayList<PVector> coords = new ArrayList<PVector>();
           int splitX = cols / 2;
           int splitY = rows / 2;
           
           // Pass 1: Add Main Diagonal Blocks (Top-Left, Bottom-Right)
           for (int i = 0; i < cols; i++) {
               for (int j = 0; j < rows; j++) {
                   boolean isTL = (i < splitX && j < splitY);
                   boolean isBR = (i >= splitX && j >= splitY);
                   if (isTL || isBR) {
                       coords.add(new PVector(i, j));
                   }
               }
           }
           
           // Pass 2: Add Off-Diagonal Blocks (Top-Right, Bottom-Left)
           for (int i = 0; i < cols; i++) {
               for (int j = 0; j < rows; j++) {
                   boolean isTR = (i >= splitX && j < splitY);
                   boolean isBL = (i < splitX && j >= splitY);
                   if (isTR || isBL) {
                       coords.add(new PVector(i, j));
                   }
               }
           }
           
           for(int k=0; k<totalCells; k++) {
               PVector p = coords.get(k);
               cells[int(p.x)][int(p.y)] = valPool[k];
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
