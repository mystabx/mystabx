import {
  ColorType,
  CrosshairMode,
  type DeepPartial,
  type ChartOptions,
} from "lightweight-charts";

/** Dark terminal theme + CN 红涨绿跌 candle colors. */
export const CHART_UP = "#f23645";
export const CHART_DOWN = "#089981";
export const CHART_UP_VOL = "rgba(242,54,69,.5)";
export const CHART_DOWN_VOL = "rgba(8,153,129,.5)";

export const darkChartOptions: DeepPartial<ChartOptions> = {
  autoSize: true,
  layout: {
    background: { type: ColorType.Solid, color: "#0d1117" },
    textColor: "#c9d1d9",
    panes: {
      separatorColor: "#30363d",
      separatorHoverColor: "rgba(88,166,255,.2)",
      enableResize: true,
    },
  },
  grid: {
    vertLines: { color: "#161b22" },
    horzLines: { color: "#161b22" },
  },
  crosshair: { mode: CrosshairMode.Normal },
  rightPriceScale: { borderColor: "#30363d" },
  timeScale: {
    borderColor: "#30363d",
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
