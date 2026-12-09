import {
  ColorType,
  CrosshairMode,
  type DeepPartial,
  type ChartOptions,
} from "lightweight-charts";

/**
 * Dark terminal theme + CN 红涨绿跌.
 * Values mirror CSS `--mx-*` tokens; LWC needs concrete colors (no CSS vars).
 */
export const CHART_UP = "#f23645";
export const CHART_DOWN = "#089981";
export const CHART_UP_VOL = "rgba(242,54,69,.5)";
export const CHART_DOWN_VOL = "rgba(8,153,129,.5)";
export const CHART_BG = "#0d1117";
export const CHART_TEXT = "#c9d1d9";
export const CHART_BORDER = "#30363d";
export const CHART_GRID = "#161b22";
export const CHART_ACCENT = "#58a6ff";
export const CHART_WARN = "#f0b90b";

export const darkChartOptions: DeepPartial<ChartOptions> = {
  autoSize: true,
  layout: {
    background: { type: ColorType.Solid, color: CHART_BG },
    textColor: CHART_TEXT,
    panes: {
      separatorColor: CHART_BORDER,
      separatorHoverColor: "rgba(88,166,255,.2)",
      enableResize: true,
    },
  },
  grid: {
    vertLines: { color: CHART_GRID },
    horzLines: { color: CHART_GRID },
  },
  crosshair: { mode: CrosshairMode.Normal },
  rightPriceScale: { borderColor: CHART_BORDER },
  timeScale: {
    borderColor: CHART_BORDER,
    timeVisible: true,
    secondsVisible: false,
    rightOffset: 4,
    barSpacing: 6,
  },
  localization: { locale: "zh-CN" },
};

export function candleColors() {
  return {
    upColor: CHART_UP,
    downColor: CHART_DOWN,
    borderVisible: false as const,
    wickUpColor: CHART_UP,
    wickDownColor: CHART_DOWN,
  };
}
