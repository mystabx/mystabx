import {
  ColorType,
  CrosshairMode,
  type DeepPartial,
  type ChartOptions,
} from "lightweight-charts";

/**
 * CN 红涨绿跌 + light/dark chart skins matching app `data-theme`.
 * LWC needs concrete colors (no CSS vars).
 */
export const CHART_UP = "#f23645";
export const CHART_DOWN = "#089981";
export const CHART_UP_VOL = "rgba(242,54,69,.5)";
export const CHART_DOWN_VOL = "rgba(8,153,129,.5)";
export const CHART_ACCENT = "#58a6ff";
export const CHART_WARN = "#f0b90b";

/** @deprecated Prefer chartColors(mode).bg — kept for callers that assume dark. */
export const CHART_BG = "#0d1117";
/** @deprecated Prefer chartColors(mode).text */
export const CHART_TEXT = "#c9d1d9";
/** @deprecated Prefer chartColors(mode).border */
export const CHART_BORDER = "#30363d";
/** @deprecated Prefer chartColors(mode).grid */
export const CHART_GRID = "#161b22";

export type ChartThemeMode = "light" | "dark";

export type ChartColorSet = {
  bg: string;
  text: string;
  border: string;
  grid: string;
  separatorHover: string;
  preCloseLine: string;
};

const DARK_COLORS: ChartColorSet = {
  bg: "#0d1117",
  text: "#c9d1d9",
  border: "#30363d",
  grid: "#161b22",
  separatorHover: "rgba(88,166,255,.2)",
  preCloseLine: "rgba(201,209,217,.55)",
};

const LIGHT_COLORS: ChartColorSet = {
  bg: "#ffffff",
  text: "#15201b",
  border: "#d7dee8",
  grid: "#eef2f7",
  separatorHover: "rgba(36,67,181,.18)",
  preCloseLine: "rgba(94,107,100,.55)",
};

export function chartColors(mode: ChartThemeMode): ChartColorSet {
  return mode === "light" ? LIGHT_COLORS : DARK_COLORS;
}

function buildChartOptions(colors: ChartColorSet): DeepPartial<ChartOptions> {
  return {
    autoSize: true,
    layout: {
      background: { type: ColorType.Solid, color: colors.bg },
      textColor: colors.text,
      attributionLogo: false,
      panes: {
        separatorColor: colors.border,
        separatorHoverColor: colors.separatorHover,
        enableResize: true,
      },
    },
    grid: {
      vertLines: { color: colors.grid },
      horzLines: { color: colors.grid },
    },
    crosshair: { mode: CrosshairMode.Normal },
    rightPriceScale: { borderColor: colors.border },
    timeScale: {
      borderColor: colors.border,
      timeVisible: true,
      secondsVisible: false,
      rightOffset: 4,
      barSpacing: 6,
    },
    localization: { locale: "zh-CN" },
  };
}

export const darkChartOptions: DeepPartial<ChartOptions> =
  buildChartOptions(DARK_COLORS);

export const lightChartOptions: DeepPartial<ChartOptions> =
  buildChartOptions(LIGHT_COLORS);

/** Layout/grid/scale options for the resolved app theme (no recreate needed). */
export function chartOptionsFor(
  mode: ChartThemeMode,
): DeepPartial<ChartOptions> {
  return mode === "light" ? lightChartOptions : darkChartOptions;
}

export function candleColors() {
  return {
    upColor: CHART_UP,
    downColor: CHART_DOWN,
    borderVisible: false as const,
    wickUpColor: CHART_UP,
    wickDownColor: CHART_DOWN,
  };
}
