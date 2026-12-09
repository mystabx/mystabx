/** Pure indicator math (MACD / RSI / MA). No Vue / chart API deps. */

export function sma(values: number[], period: number): (number | null)[] {
  const out: (number | null)[] = [];
  let sum = 0;
  for (let i = 0; i < values.length; i++) {
    sum += values[i];
    if (i >= period) sum -= values[i - period];
    out.push(i >= period - 1 ? sum / period : null);
  }
  return out;
}

export function ema(values: number[], period: number): (number | null)[] {
  const out: (number | null)[] = [];
  if (!values.length || period < 1) return out;
  const k = 2 / (period + 1);
  let prev: number | null = null;
  for (let i = 0; i < values.length; i++) {
    const v = values[i];
    if (!Number.isFinite(v)) {
      out.push(null);
      continue;
    }
    if (prev == null) {
      if (i < period - 1) {
        out.push(null);
        continue;
      }
      let sum = 0;
      for (let j = i - period + 1; j <= i; j++) sum += values[j];
      prev = sum / period;
      out.push(prev);
      continue;
    }
    prev = v * k + prev * (1 - k);
    out.push(prev);
  }
  return out;
}

export type MacdPoint = {
  dif: number | null;
  dea: number | null;
  hist: number | null;
};

/** Classic MACD(12,26,9) from close series. */
export function computeMacd(
  closes: number[],
  fast = 12,
  slow = 26,
  signal = 9,
): MacdPoint[] {
  const emaFast = ema(closes, fast);
  const emaSlow = ema(closes, slow);
  const dif: (number | null)[] = closes.map((_, i) => {
    const a = emaFast[i];
    const b = emaSlow[i];
    if (a == null || b == null) return null;
    return a - b;
  });
  const deaRaw: (number | null)[] = [];
  {
    const k = 2 / (signal + 1);
    let prev: number | null = null;
    let seen = 0;
    for (let i = 0; i < dif.length; i++) {
      const v = dif[i];
      if (v == null) {
        deaRaw.push(null);
        continue;
      }
      seen += 1;
      if (prev == null) {
        if (seen < signal) {
          deaRaw.push(null);
          continue;
        }
        let sum = 0;
        let n = 0;
        for (let j = i; j >= 0 && n < signal; j--) {
          if (dif[j] != null) {
            sum += dif[j] as number;
            n += 1;
          }
        }
        prev = n === signal ? sum / signal : v;
        deaRaw.push(prev);
        continue;
      }
      prev = v * k + prev * (1 - k);
      deaRaw.push(prev);
    }
  }
  return closes.map((_, i) => {
    const d = dif[i];
    const e = deaRaw[i];
    return {
      dif: d,
      dea: e,
      hist: d != null && e != null ? (d - e) * 2 : null,
    };
  });
}

/** RSI(14) from closes; null until warm-up. */
export function computeRsi(closes: number[], period = 14): (number | null)[] {
  const out: (number | null)[] = closes.map(() => null);
  if (closes.length < period + 1) return out;
  let gain = 0;
  let loss = 0;
  for (let i = 1; i <= period; i++) {
    const d = closes[i] - closes[i - 1];
    if (d >= 0) gain += d;
    else loss -= d;
  }
  let avgGain = gain / period;
  let avgLoss = loss / period;
  out[period] =
    avgLoss === 0 ? 100 : 100 - 100 / (1 + avgGain / avgLoss);
  for (let i = period + 1; i < closes.length; i++) {
    const d = closes[i] - closes[i - 1];
    const g = d > 0 ? d : 0;
    const l = d < 0 ? -d : 0;
    avgGain = (avgGain * (period - 1) + g) / period;
    avgLoss = (avgLoss * (period - 1) + l) / period;
    out[i] =
      avgLoss === 0 ? 100 : 100 - 100 / (1 + avgGain / avgLoss);
  }
  return out;
}
