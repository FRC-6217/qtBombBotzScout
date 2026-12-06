# Additional clean files
cmake_minimum_required(VERSION 3.16)

if("${CONFIG}" STREQUAL "" OR "${CONFIG}" STREQUAL "Debug")
  file(REMOVE_RECURSE
  "BombBotzScout_autogen"
  "CMakeFiles\\BombBotzScout_autogen.dir\\AutogenUsed.txt"
  "CMakeFiles\\BombBotzScout_autogen.dir\\ParseCache.txt"
  )
endif()
