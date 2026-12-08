# mystabx-gateway — CTP optional; default mock/OFF builds without SDK libs
cmake_minimum_required(VERSION 3.20)

add_library(mystabx-gateway INTERFACE)
add_library(mystabx::gateway ALIAS mystabx-gateway)

target_include_directories(mystabx-gateway INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/include"
)

# Prefer root-configured path; fall back to architecture default
if(NOT DEFINED MYSTABX_CTP_ROOT)
  set(MYSTABX_CTP_ROOT "${CMAKE_SOURCE_DIR}/third_party/ctp")
endif()

# macOS frameworks live under macos-universal/ (fat x86_64+arm64), sibling of linux-x86_64/
set(MYSTABX_CTP_MACOS_DIR "${MYSTABX_CTP_ROOT}/macos-universal/lib")

set(_mystabx_ctp_linked FALSE)

if(MYSTABX_WITH_CTP)
  if(NOT EXISTS "${MYSTABX_CTP_ROOT}/include/ThostFtdcMdApi.h")
    message(FATAL_ERROR
      "MYSTABX_WITH_CTP=ON but headers missing under ${MYSTABX_CTP_ROOT}/include\n"
      "Place ThostFtdc*.h from the official SFIT CTP package there.\n"
      "See third_party/ctp/README.md")
  endif()
  target_compile_definitions(mystabx-gateway INTERFACE MYSTABX_WITH_CTP=1)
  target_include_directories(mystabx-gateway INTERFACE "${MYSTABX_CTP_ROOT}/include")

  if(APPLE)
    set(_ctp_md_fw "${MYSTABX_CTP_MACOS_DIR}/thostmduserapi_se.framework")
    set(_ctp_td_fw "${MYSTABX_CTP_MACOS_DIR}/thosttraderapi_se.framework")
    if(EXISTS "${_ctp_md_fw}" AND EXISTS "${_ctp_td_fw}")
      target_link_libraries(mystabx-gateway INTERFACE
        "-F${MYSTABX_CTP_MACOS_DIR}"
        "-framework thostmduserapi_se"
        "-framework thosttraderapi_se"
      )
      set(_mystabx_ctp_linked TRUE)
      message(STATUS "mystabx-gateway: MYSTABX_WITH_CTP linked macos-universal frameworks")
    else()
      message(WARNING
        "mystabx-gateway: CTP headers present but macos-universal/lib/*.framework missing.\n"
        "Copy thostmduserapi_se.framework and thosttraderapi_se.framework into:\n"
        "  ${MYSTABX_CTP_MACOS_DIR}/\n"
        "See third_party/ctp/macos-universal/README.md")
    endif()
  else()
    set(_ctp_md_so "${MYSTABX_CTP_ROOT}/linux-x86_64/lib/libthostmduserapi_se.so")
    set(_ctp_td_so "${MYSTABX_CTP_ROOT}/linux-x86_64/lib/libthosttraderapi_se.so")
    if(EXISTS "${_ctp_md_so}" AND EXISTS "${_ctp_td_so}")
      target_link_libraries(mystabx-gateway INTERFACE
        "${_ctp_md_so}"
        "${_ctp_td_so}"
      )
      set(_mystabx_ctp_linked TRUE)
      message(STATUS "mystabx-gateway: MYSTABX_WITH_CTP linked linux-x86_64 .so")
    else()
      message(WARNING
        "mystabx-gateway: CTP headers present but linux .so missing under "
        "${MYSTABX_CTP_ROOT}/linux-x86_64/lib/")
    endif()
  endif()
else()
  message(STATUS "mystabx-gateway: building without CTP SDK (MYSTABX_WITH_CTP=OFF)")
endif()

# JSONL Md feed for server_api / Python MD bridge (process pipe). Requires linked CTP.
if(MYSTABX_WITH_CTP AND _mystabx_ctp_linked)
  add_executable(mystabx-md-feed
    "${CMAKE_CURRENT_SOURCE_DIR}/src/md_feed_main.cpp"
  )
  target_compile_features(mystabx-md-feed PRIVATE cxx_std_20)
  target_include_directories(mystabx-md-feed PRIVATE "${MYSTABX_CTP_ROOT}/include")
  if(APPLE)
    target_link_libraries(mystabx-md-feed PRIVATE
      "-F${MYSTABX_CTP_MACOS_DIR}"
      "-framework thostmduserapi_se"
    )
    set_target_properties(mystabx-md-feed PROPERTIES
      BUILD_RPATH "${MYSTABX_CTP_MACOS_DIR}"
      INSTALL_RPATH "${MYSTABX_CTP_MACOS_DIR}"
    )
  else()
    target_link_libraries(mystabx-md-feed PRIVATE
      "${MYSTABX_CTP_ROOT}/linux-x86_64/lib/libthostmduserapi_se.so"
    )
    set_target_properties(mystabx-md-feed PROPERTIES
      BUILD_RPATH "${MYSTABX_CTP_ROOT}/linux-x86_64/lib"
      INSTALL_RPATH "${MYSTABX_CTP_ROOT}/linux-x86_64/lib"
    )
  endif()
  message(STATUS "mystabx-gateway: mystabx-md-feed executable enabled")
endif()
