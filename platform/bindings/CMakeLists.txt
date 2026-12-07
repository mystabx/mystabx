# Optional: nanobind → research._engine
# Enable with -DMYSTABX_BUILD_BINDINGS=ON after nanobind is available.
message(STATUS "mystabx bindings: stub CMake (enable MYSTABX_BUILD_BINDINGS when ready)")

# Placeholder target so the directory is part of the superbuild story.
add_custom_target(mystabx_bindings_stub
  COMMENT "research._engine nanobind extension not built in skeleton (OFF by default)"
)
