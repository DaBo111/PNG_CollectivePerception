class Agent {
  PVector pos;
  float heading;
  int nextTurnFrame;

  boolean isDisruptor = false;

  float[] quality = {0.5, 0.5};
  HashMap<Integer, Float>[] lexicon = new HashMap[2];
  ArrayList<Message> inbox = new ArrayList<>();

  Agent(float x, float y, boolean disruptor, int currentFrame) {
    pos = new PVector(x, y);
    isDisruptor = disruptor;
    heading = random(TWO_PI);
    scheduleNextTurn(currentFrame);
    lexicon[0] = new HashMap<>();
    lexicon[1] = new HashMap<>();
  }

  void scheduleNextTurn(int currentFrame) {
    nextTurnFrame = currentFrame + int(random(0.5, 1.5) * TURN_INTERVAL);
  }

  // ===== Movement =====
  // Updated to accept boundary dimensions explicitly to support varying scales in parallel tasks
  void move(ArrayList<Agent> agents, int currentFrame, float worldWidth, float worldHeight) {
    // 1. Separation
    PVector separate = new PVector();
    int count = 0;
    float sepDist = CELL_SIZE * 1.5;
    float sepDistSq = sepDist * sepDist;
    
    for (Agent other : agents) {
      // Optimization: use distSq to avoid sqrt and object creation
      float dx = pos.x - other.pos.x;
      float dy = pos.y - other.pos.y;
      float dSq = dx*dx + dy*dy;
      
      if (dSq > 0 && dSq < sepDistSq) {
        PVector diff = new PVector(dx, dy); // Only create PVector if within range
        diff.normalize();
        diff.div(sqrt(dSq)); 
        separate.add(diff);
        count++;
      }
    }
    
    if (count > 0) {
      separate.div(count);
      separate.setMag(MOVE_SPEED);
      // Adjust heading slightly away from neighbors
      PVector vel = PVector.fromAngle(heading).mult(MOVE_SPEED);
      vel.lerp(separate, 0.1); 
      heading = vel.heading();
    }

    // 2. Random Turn
    if (currentFrame >= nextTurnFrame) {
      heading += random(-PI, PI);
      scheduleNextTurn(currentFrame);
    }
    
    // 3. Update Position & Bubble Bounce
    PVector vel = PVector.fromAngle(heading).mult(MOVE_SPEED);
    pos.add(vel);

    if (pos.x < 0 || pos.x > worldWidth) {
      pos.x = constrain(pos.x, 0, worldWidth);
      vel.x *= -1;
      heading = vel.heading();
    }
    
    if (pos.y < 0 || pos.y > worldHeight) {
      pos.y = constrain(pos.y, 0, worldHeight);
      vel.y *= -1;
      heading = vel.heading();
    }
  }

  // ===== Quality Estimation =====
  void updateQualityFromSensing(int sensed) {
    float q = quality[sensed];
    q = min(QUALITY_CAP, q + EPS_SENS);
    quality[sensed] = q;
    normalizeQuality();
  }

  void updateQualityFromCommunication(int option) {
    float q = quality[option];
    q = min(QUALITY_CAP, q + EPS_COMM);
    quality[option] = q;
    normalizeQuality();
  }

  void normalizeQuality() {
    float sum = quality[0] + quality[1];
    if (sum > 0) {
      quality[0] /= sum;
      quality[1] /= sum;
    }
  }

  int getOpinion() {
    if (quality[0] > quality[1]) return 0;
    if (quality[1] > quality[0]) return 1;
    // Tie-break
    return random(1) < 0.5 ? 0 : 1; 
  }

  // ===== Word Selection =====

  int getBestWord(int option) {
    HashMap<Integer, Float> m = lexicon[option];

    if (m.isEmpty()) {
      int w = int(random(256));
      m.put(w, 0.5);
      return w;
    }

    int bestW = -1;
    float bestS = -1;
    for (int w : m.keySet()) {
      if (m.get(w) > bestS) {
        bestS = m.get(w);
        bestW = w;
      }
    }
    return bestW;
  }

  // ===== Opinion Communication =====

  void broadcastOpinion(ArrayList<Agent> agents, int commMode) {
    int opinion = getOpinion();
    int content = -1;
    
    int targetOpinion = opinion;
    if (isDisruptor && DISRUPTOR_TYPE.equals("Opinion_disruptor")) {
        // Broadcast the non-dominant opinion (assuming dominant is opinion)
        // Actually, request says "non-dominant option (in the opinion)"
        // It likely means flipping their own opinion or broadcasting the opposite of what they believe?
        // "broadcast the word ... or the opinion... corresponding to the non-dominant option"
        // Since we don't know global "dominant" strictly here, assuming it means 
        // broadcasting the opposite of their current opinion (subversion)
        targetOpinion = 1 - opinion;
    }

    if (commMode == MODE_PERFECT) {
      content = targetOpinion; 
    } else {
      content = getBestWord(targetOpinion); 
    }
    
    float commRadiusSq = COMM_RADIUS * COMM_RADIUS;

    for (Agent other : agents) {
      if (other != this) {
         float dx = pos.x - other.pos.x;
         float dy = pos.y - other.pos.y;
         if (dx*dx + dy*dy < commRadiusSq) {
           other.inbox.add(new Message(Message.OPINION, content));
         }
      }
    }
  }

  int inferOpinionFromWord(int word) {
    // Optimization: Avoid creating HashMap for scores since we have binary opinions (0 and 1)
    float s0 = 0, s1 = 0;
    
    // Check Option 0
    if (lexicon[0].containsKey(word)) {
        s0 = getNormalizedWeight(0, word);
    }
    // Check Option 1
    if (lexicon[1].containsKey(word)) {
        s1 = getNormalizedWeight(1, word);
    }
    
    float totalScore = s0 + s1;
    
    if (totalScore == 0) {
      return int(random(2)); // Random guess if no info
    }
    
    // Weighted sample
    if (random(totalScore) < s0) {
        return 0;
    } else {
        return 1;
    }
  }

  // ===== Probabilistic Naming Game =====

  void broadcastPNG(ArrayList<Agent> agents) {
    int o0 = getOpinion();
    int o1 = 1 - o0;

    int w0 = getBestWord(o0);
    int w1 = getBestWord(o1);
    
    // If agent is an NG disruptor, reverse the order
    // Order matters for the receiver: (word for preferred, word for non-preferred)
    if (isDisruptor && DISRUPTOR_TYPE.equals("NG_disruptor")) {
       int tempW = w0;
       w0 = w1;
       w1 = tempW;
    }

    float commRadiusSq = COMM_RADIUS * COMM_RADIUS;

    for (Agent other : agents) {
      if (other != this) {
         float dx = pos.x - other.pos.x;
         float dy = pos.y - other.pos.y;
         if (dx*dx + dy*dy < commRadiusSq) {
           other.inbox.add(new Message(Message.PNG, w0, w1));
         }
      }
    }
  }

  void processInbox(Environment env, int commMode) {
    int sensed = env.sense(pos.x, pos.y);

    for (Message m : inbox) {
      if (m.type == Message.OPINION) {
        int inferredOp = -1;
        if (commMode == MODE_PERFECT) {
           inferredOp = m.w0; // In Perfect mode, w0 is the opinion
        } else {
           inferredOp = inferOpinionFromWord(m.w0); // In PNG mode, w0 is a word
        }
        updateQualityFromCommunication(inferredOp);
      } else if (m.type == Message.PNG) {
        pngHear(m.w0, sensed, true);
        pngHear(m.w1, 1 - sensed, false);
      }
    }
    inbox.clear();
    removeHomonyms();
  }

  void removeHomonyms() {
    int w0 = getBestWordNoCreate(0);
    int w1 = getBestWordNoCreate(1);

    if (w0 != -1 && w0 == w1) {
       lexicon[0].remove(w0);
       lexicon[1].remove(w1);
    }
  }

  int getBestWordNoCreate(int option) {
    HashMap<Integer, Float> m = lexicon[option];
    if (m == null || m.isEmpty()) return -1;

    int bestW = -1;
    float bestS = -1;
    for (int w : m.keySet()) {
      if (m.get(w) > bestS) {
        bestS = m.get(w);
        bestW = w;
      }
    }
    return bestW;
  }

  void pngHear(int word, int sensed_option, boolean dominant) {
    // Optimization: Avoid HashMap allocation for option weights. Options are 0 and 1.
    float[] weights = new float[2]; // Index 0 -> logic for op 0, Index 1 -> logic for op 1
    
    int current_opinion = getOpinion();
    float quality_opinion = quality[current_opinion]; 
    float quality_opinion_sqrd = quality_opinion * quality_opinion;
    float CBIAS_sqrd = CBIAS * CBIAS;

    for (int o = 0; o <= 1; o++) {
      boolean hasWord = lexicon[o].containsKey(word);
      float assocWeight = 0;
      float assocWeight_sqrd = 0;
      
      if (hasWord) {
        assocWeight = getNormalizedWeight(o, word);
        assocWeight_sqrd = assocWeight * assocWeight;
      }
      
      // ===== Word association weight =====
      weights[o] = hasWord ? assocWeight_sqrd : 0f;

      // ===== Estimated quality weight =====
      if ((o == current_opinion && dominant) || (o != current_opinion && !dominant)) {
        if (hasWord) {
          float qWeight = quality_opinion * Math.min(assocWeight, 1 - assocWeight);
          weights[o] += qWeight;
        } else {
          weights[o] += quality_opinion_sqrd;
        }
      }

      // ===== bias weight =====
      if (o == sensed_option) {
        int sign = dominant ? 1 : -1;
        if (hasWord) {
          float qWeight = sign * CBIAS * Math.min(assocWeight, 1 - assocWeight);
          weights[o] += qWeight;
        } else {
           weights[o] += sign * CBIAS_sqrd;
        }
      }
    }

    // Select option based on weights
    float totalWeight = weights[0] + weights[1];
    
    int selectedOption = 0;
    // If weights are positive and exist, sample. Otherwise default/fallback (usually 0 or stay same)
    // Note: Original code falls back to '0' if totalWeight==0, we keep that behavior.
    if (totalWeight > 0) {
       if (random(totalWeight) < weights[0]) selectedOption = 0;
       else selectedOption = 1;
    } else {
       // If total weight is 0 or negative (due to bias?), original code would return/break.
       // Original: "if (totalWeight == 0) return;"
       if (totalWeight == 0) return;
       // If totalWeight < 0 from negative bias, random() might behave oddly or throw error. 
       // Assuming weights summed > 0 usually. If not, safe fallback.
       selectedOption = 0;
    }

    // Update lexicon
    // lexicon.putIfAbsent... no need
    HashMap<Integer, Float> wordMap = lexicon[selectedOption];
    wordMap.putIfAbsent(word, 0.5f);
    
    // Increase weight of the heard word
    float currentW = wordMap.get(word);
    float newWeight = currentW + (DELTA_INC * (1 - currentW));
    wordMap.put(word, newWeight);
    
    // Decrease weights of other words: Use Iterator to avoid ArrayList allocation
    java.util.Iterator<java.util.Map.Entry<Integer, Float>> it = wordMap.entrySet().iterator();
    while (it.hasNext()) {
        java.util.Map.Entry<Integer, Float> entry = it.next();
        int w = entry.getKey();
        
        if (w != word) {
             float oldW = entry.getValue();
             float decWeight = oldW - (DELTA_INH * oldW);
             
             if (decWeight < EPS_MIN) {
                 it.remove();
             } else {
                 entry.setValue(decWeight);
             }
        }
    }
  }
  

  // ===== Utilities =====
  float getNormalizedWeight(int option, int word) {
    HashMap<Integer, Float> map = lexicon[option];
    float total = 0;
    for (float v : map.values()) total += v;
    if (total == 0) return 0;
    return map.getOrDefault(word, 0f) / total;
  }

  // ===== Rendering =====
  void draw() {
    int op = getOpinion();
    fill(op == 1 ? color(0, 200, 0) : color(200, 0, 0));
    
    if (isDisruptor) {
        stroke(255, 255, 0); // Yellow outline for disruptors
        strokeWeight(3);
    } else {
        stroke(0);
        strokeWeight(1);
    }
    
    ellipse(pos.x, pos.y, 35, 35);
    strokeWeight(1); // Reset
  }
}
