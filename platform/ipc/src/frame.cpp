#include "mystabx/ipc/frame.hpp"

#include <cstring>

namespace mystabx::ipc {

std::vector<std::byte> FrameCodec::encode(std::uint16_t type, std::span<const std::byte> payload) {
  FrameHeader header{};
  header.length = static_cast<std::uint32_t>(payload.size());
  header.type = type;

  std::vector<std::byte> out(sizeof(FrameHeader) + payload.size());
  std::memcpy(out.data(), &header, sizeof(FrameHeader));
  if (!payload.empty()) {
    std::memcpy(out.data() + sizeof(FrameHeader), payload.data(), payload.size());
  }
  return out;
}

bool FrameCodec::try_decode(std::span<const std::byte> buffer, FrameHeader& out_header,
                            std::span<const std::byte>& out_payload) {
  if (buffer.size() < sizeof(FrameHeader)) {
    return false;
  }
  std::memcpy(&out_header, buffer.data(), sizeof(FrameHeader));
  if (out_header.magic != 0x4D535458) {
    return false;
  }
  const auto total = sizeof(FrameHeader) + static_cast<std::size_t>(out_header.length);
  if (buffer.size() < total) {
    return false;
  }
  out_payload = buffer.subspan(sizeof(FrameHeader), out_header.length);
  return true;
}

}  // namespace mystabx::ipc
