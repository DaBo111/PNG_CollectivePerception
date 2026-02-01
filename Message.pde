class Message {
  static final int OPINION = 0;
  static final int PNG = 1;

  int type;
  int w0, w1;

  Message(int type, int w0, int w1) {
    this.type = type;
    this.w0 = w0;
    this.w1 = w1;
  }

  Message(int type, int w0) {
    this(type, w0, -1);
  }
}
