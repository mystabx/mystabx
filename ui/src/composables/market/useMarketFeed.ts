/**
 * Planned markets feed API (ref-counted subscriptions).
 * Currently aliases `useMdSocket`; migrate call sites gradually.
 */
export {
  useMdSocket as useMarketFeed,
  useMdSocket,
  type EnvLabel,
  type MdConnState,
  type MdSource,
} from "../useMdSocket";
