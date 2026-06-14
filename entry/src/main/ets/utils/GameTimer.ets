export class GameTimer {
  private callback: (deltaTime: number, currentTime: number) => void;
  private lastTime: number = 0;
  private isRunning: boolean = false;
  private paused: boolean = false;
  private pauseStartTime: number = 0;
  private totalPausedTime: number = 0;

  constructor(callback: (deltaTime: number, currentTime: number) => void) {
    this.callback = callback;
  }

  start(): void {
    if (this.isRunning) return;

    this.isRunning = true;
    this.paused = false;
    this.lastTime = Date.now();
    this.totalPausedTime = 0;

    this.tick();
  }

  private tick(): void {
    if (!this.isRunning) return;

    if (!this.paused) {
      const now = Date.now();
      const adjustedNow = now - this.totalPausedTime;
      const deltaTime = adjustedNow - this.lastTime;

      this.callback(deltaTime, adjustedNow);
      this.lastTime = adjustedNow;
    }

    setTimeout(() => this.tick(), 16);
  }

  pause(): void {
    if (this.paused || !this.isRunning) return;

    this.paused = true;
    this.pauseStartTime = Date.now();
  }

  resume(): void {
    if (!this.paused || !this.isRunning) return;

    this.paused = false;
    const pauseDuration = Date.now() - this.pauseStartTime;
    this.totalPausedTime += pauseDuration;
  }

  stop(): void {
    this.isRunning = false;
  }

  isPaused(): boolean {
    return this.paused;
  }

  isActive(): boolean {
    return this.isRunning;
  }
}
