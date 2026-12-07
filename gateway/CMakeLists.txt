add_library(mystabx_gateway_lib
  src/callback_queue.cpp
  src/gateway.cpp
)
add_library(mystabx::gateway ALIAS mystabx_gateway_lib)

target_include_directories(mystabx_gateway_lib
  PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)

target_compile_features(mystabx_gateway_lib PUBLIC cxx_std_20)

add_executable(mystabx-gateway src/main.cpp)
target_link_libraries(mystabx-gateway PRIVATE mystabx::gateway)

# CTP is optional and must not leak into engine (architecture A8 / R11).
set(MYSTABX_CTP_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/third_party/ctp")
if(MYSTABX_WITH_CTP)
  if(NOT EXISTS "${MYSTABX_CTP_ROOT}/include/ThostFtdcMdApi.h")
    message(FATAL_ERROR
      "MYSTABX_WITH_CTP=ON but headers missing under ${MYSTABX_CTP_ROOT}/include\n"
      "Place ThostFtdc*.h from the official SFIT CTP package there.")
  endif()
  target_compile_definitions(mystabx_gateway_lib PUBLIC MYSTABX_WITH_CTP=1)
  target_include_directories(mystabx_gateway_lib PUBLIC "${MYSTABX_CTP_ROOT}/include")
  if(APPLE)
    set(_ctp_md_fw "${MYSTABX_CTP_ROOT}/lib/thostmduserapi_se.framework")
    set(_ctp_td_fw "${MYSTABX_CTP_ROOT}/lib/thosttraderapi_se.framework")
    if(EXISTS "${_ctp_md_fw}" AND EXISTS "${_ctp_td_fw}")
      target_link_libraries(mystabx_gateway_lib PUBLIC
        "-F${MYSTABX_CTP_ROOT}/lib"
        "-framework thostmduserapi_se"
        "-framework thosttraderapi_se"
      )
      set_target_properties(mystabx-gateway PROPERTIES
        BUILD_RPATH "${MYSTABX_CTP_ROOT}/lib"
        INSTALL_RPATH "${MYSTABX_CTP_ROOT}/lib"
      )
      message(STATUS "mystabx-gateway: MYSTABX_WITH_CTP linked macOS frameworks")
    else()
      message(WARNING
        "mystabx-gateway: CTP headers present but lib/*.framework missing.\n"
        "Copy thostmduserapi_se.framework and thosttraderapi_se.framework into:\n"
        "  ${MYSTABX_CTP_ROOT}/lib/\n"
        "See gateway/third_party/ctp/README.md")
    endif()
  else()
    set(_ctp_md_so "${MYSTABX_CTP_ROOT}/linux-x86_64/lib/libthostmduserapi_se.so")
    set(_ctp_td_so "${MYSTABX_CTP_ROOT}/linux-x86_64/lib/libthosttraderapi_se.so")
    if(EXISTS "${_ctp_md_so}" AND EXISTS "${_ctp_td_so}")
      target_link_libraries(mystabx_gateway_lib PUBLIC
        "${_ctp_md_so}"
        "${_ctp_td_so}"
      )
      set_target_properties(mystabx-gateway PROPERTIES
        BUILD_RPATH "${MYSTABX_CTP_ROOT}/linux-x86_64/lib"
        INSTALL_RPATH "${MYSTABX_CTP_ROOT}/linux-x86_64/lib"
      )
      message(STATUS "mystabx-gateway: MYSTABX_WITH_CTP linked linux-x86_64 .so")
    else()
      message(WARNING
        "mystabx-gateway: CTP headers present but linux .so missing under "
        "${MYSTABX_CTP_ROOT}/linux-x86_64/lib/")
    endif()
  endif()
else()
  message(STATUS "mystabx-gateway: building mock-only (no CTP SDK)")
endif()
