export type Tick = {
  ts: number
  last: number
  volume: number
}

/** Fixed-capacity ring for hot market data (outside Vue deep reactivity). */
export class TickRingBuffer {
  private readonly data: (Tick | undefined)[]
  private write = 0
  private count = 0
  readonly capacity: number

  constructor(capacity: number) {
    this.capacity = capacity
    this.data = new Array(capacity)
  }

  push(tick: Tick): void {
    this.data[this.write] = tick
    this.write = (this.write + 1) % this.capacity
    this.count = Math.min(this.count + 1, this.capacity)
  }

  get size(): number {
    return this.count
  }

  latest(): Tick | undefined {
    if (this.count === 0) return undefined
    const idx = (this.write - 1 + this.capacity) % this.capacity
    return this.data[idx]
  }
}
