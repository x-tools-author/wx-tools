# * argRoot          工作路径
# * argTarget        构建目标
# * argTemplate      模板文件
# * ----------------------------
# * argPacketName           包/标识/名称
# * argPacketVersion        版本
# * argPackageDisplayName   显示名称
# * argRenameTarget         重命名目标,构建目标与包名不一致时可以指定该参数

if(argRenameTarget)
  execute_process(COMMAND ${CMAKE_COMMAND} -E rm -r ${argPacketName} || true
                  WORKING_DIRECTORY ${argRoot})
  execute_process(COMMAND ${CMAKE_COMMAND} -E copy_directory ${argTarget} ${argPacketName}
                  WORKING_DIRECTORY ${argRoot})
  execute_process(COMMAND ${CMAKE_COMMAND} -E rename ${argPacketName}/${argTarget}.exe
                          ${argPacketName}/${argPacketName}.exe WORKING_DIRECTORY ${argRoot})
  execute_process(COMMAND ${CMAKE_COMMAND} -E tar "cf" ${argPacketName}.zip "--format=zip"
                          "${argPacketName}" WORKING_DIRECTORY ${argRoot})
  set(argTarget ${argPacketName})
else()
  execute_process(COMMAND ${CMAKE_COMMAND} -E tar "cf" ${argTarget}.zip "--format=zip"
                          "${argTarget}" WORKING_DIRECTORY ${argRoot})
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E copy ${argTemplate} ${argTarget}.xml
                WORKING_DIRECTORY ${argRoot})

set(zip_file ${argRoot}/${argTarget}.zip)
set(xml_file ${argRoot}/${argTarget}.xml)
set(msix_file
    ${argRoot}/50263Qsaker2018.${argPacketName}_${argPacketVersion}.0_x64__83fbcck3baqe6.msix)

function(wxt_ps_replace_xml old_text new_text)
  set(xml_file_ps "${xml_file}")
  set(old_text_ps "${old_text}")
  set(new_text_ps "${new_text}")
  string(REPLACE "'" "''" xml_file_ps "${xml_file_ps}")
  string(REPLACE "'" "''" old_text_ps "${old_text_ps}")
  string(REPLACE "'" "''" new_text_ps "${new_text_ps}")
  execute_process(
    COMMAND powershell -NoProfile -NonInteractive -Command
            "(Get-Content -LiteralPath '${xml_file_ps}') -replace '${old_text_ps}', '${new_text_ps}' | Set-Content -LiteralPath '${xml_file_ps}'"
    RESULT_VARIABLE ps_result)
  if(NOT ps_result EQUAL 0)
    message(FATAL_ERROR "PowerShell XML replacement failed with exit code ${ps_result}")
  endif()
endfunction()

set(old_text "xTools.msix")
set(new_text "${msix_file}")
wxt_ps_replace_xml("${old_text}" "${new_text}")

set(old_text "xTools.xml")
set(new_text "${xml_file}")
wxt_ps_replace_xml("${old_text}" "${new_text}")

set(old_text "xTools.zip")
set(new_text "${zip_file}")
wxt_ps_replace_xml("${old_text}" "${new_text}")

set(old_text "PackageDescription=\"xTools\"")
set(new_text "PackageDescription=\"${argPackageDisplayName}\"")
wxt_ps_replace_xml("${old_text}" "${new_text}")

set(old_text "PackageDisplayName=\"xTools\"")
set(new_text "PackageDisplayName=\"${argPackageDisplayName}\"")
wxt_ps_replace_xml("${old_text}" "${new_text}")

set(old_text "50263Qsaker2018.xTools")
set(new_text "50263Qsaker2018.${argPacketName}")
wxt_ps_replace_xml("${old_text}" "${new_text}")

set(old_text "1.0.0.0")
set(new_text "${argPacketVersion}.0")
wxt_ps_replace_xml("${old_text}" "${new_text}")

# * 执行打包命令，要将MsixPackagingTool.exe设置为以管理员身份运行，否则可能会不成功
# * C:\Users\user\AppData\Local\Microsoft\WindowsApps
# * C:\Users\user\AppData\Local\Packages\Microsoft.MSIXPackagingTool_8wekyb3d8bbwe\LocalState\DiagOutputDir
# * powershell -Command "MsixPackagingTool.exe create-package --template ${temperate}"
set(xml_file_ps "${xml_file}")
string(REPLACE "'" "''" xml_file_ps "${xml_file_ps}")
execute_process(
  COMMAND powershell -NoProfile -NonInteractive -Command
          "MsixPackagingTool.exe create-package --template '${xml_file_ps}'"
  OUTPUT_VARIABLE tmp
  OUTPUT_STRIP_TRAILING_WHITESPACE
  RESULT_VARIABLE ps_result)
if(NOT ps_result EQUAL 0)
  message(FATAL_ERROR "MSIX packaging failed with PowerShell exit code ${ps_result}")
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E echo "Packing finished: ${tmp}")
