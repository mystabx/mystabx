/** Shared column defs for BaseGrid (markets / trading / portfolio). */

export type ColumnDef<T> = {
  key: keyof T | string;
  title: string;
  width?: number;
  minWidth?: number;
  align?: "left" | "right" | "center";
  format?: "price" | "qty" | "money" | "percent" | "text";
  sortable?: boolean;
  pinned?: "left" | "right";
};

export function cellAlign(format?: ColumnDef<unknown>["format"]): ColumnDef<unknown>["align"] {
  if (format === "price" || format === "qty" || format === "money" || format === "percent") {
    return "right";
  }
  return "left";
}
