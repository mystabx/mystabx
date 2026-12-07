add_library(mystabx_ctp_gateway_lib
  src/callback_queue.cpp
  src/gateway.cpp
)
add_library(mystabx::ctp_gateway ALIAS mystabx_ctp_gateway_lib)

target_include_directories(mystabx_ctp_gateway_lib
  PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)

target_link_libraries(mystabx_ctp_gateway_lib
  PUBLIC
    mystabx::ipc
)

target_compile_features(mystabx_ctp_gateway_lib PUBLIC cxx_std_20)

add_executable(mystabx-ctp-gateway src/main.cpp)
target_link_libraries(mystabx-ctp-gateway PRIVATE mystabx::ctp_gateway)

# CTP is optional and must not leak into engine (A8 / R11).
set(MYSTABX_CTP_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/third_party/ctp")
if(MYSTABX_WITH_CTP)
  if(NOT EXISTS "${MYSTABX_CTP_ROOT}/include/ThostFtdcMdApi.h")
    message(FATAL_ERROR "MYSTABX_WITH_CTP=ON but headers missing under ${MYSTABX_CTP_ROOT}/include")
  endif()
  target_compile_definitions(mystabx_ctp_gateway_lib PUBLIC MYSTABX_WITH_CTP=1)
  target_include_directories(mystabx_ctp_gateway_lib PUBLIC "${MYSTABX_CTP_ROOT}/include")
  if(APPLE)
    set(_ctp_md_fw "${MYSTABX_CTP_ROOT}/lib/thostmduserapi_se.framework")
    set(_ctp_td_fw "${MYSTABX_CTP_ROOT}/lib/thosttraderapi_se.framework")
    if(EXISTS "${_ctp_md_fw}" AND EXISTS "${_ctp_td_fw}")
      target_link_libraries(mystabx_ctp_gateway_lib PUBLIC
        "-F${MYSTABX_CTP_ROOT}/lib"
        "-framework thostmduserapi_se"
        "-framework thosttraderapi_se"
      )
      set_target_properties(mystabx-ctp-gateway PROPERTIES
        BUILD_RPATH "${MYSTABX_CTP_ROOT}/lib"
        INSTALL_RPATH "${MYSTABX_CTP_ROOT}/lib"
      )
      message(STATUS "mystabx-ctp-gateway: MYSTABX_WITH_CTP linked macOS frameworks")
    else()
      message(WARNING "mystabx-ctp-gateway: CTP headers present but lib/*.framework missing; copy SDK binaries locally")
    endif()
  else()
    message(STATUS "mystabx-ctp-gateway: MYSTABX_WITH_CTP headers only (non-Apple link paths TBD)")
  endif()
else()
  message(STATUS "mystabx-ctp-gateway: building mock-only (no CTP SDK)")
endif()
