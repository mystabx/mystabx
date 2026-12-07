#pragma once

#include <cstddef>
#include <cstdint>
#include <span>
#include <vector>

namespace mystabx::ipc {

/// Length-prefixed control frame (UDS). Skeleton only — FlatBuffers payload later.
struct FrameHeader {
  std::uint32_t magic{0x4D535458}; // 'MSTX'
  std::uint32_t length{0};
  std::uint16_t type{0};
  std::uint16_t flags{0};
};

class FrameCodec {
 public:
  static std::vector<std::byte> encode(std::uint16_t type, std::span<const std::byte> payload);
  static bool try_decode(std::span<const std::byte> buffer, FrameHeader& out_header,
                         std::span<const std::byte>& out_payload);
};

}  // namespace mystabx::ipc
