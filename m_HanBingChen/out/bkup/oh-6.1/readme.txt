此目录是基于OH 6.1.0.19的源代码编译的产物

// - 必须同时更新：libscene_session_manager.z.so + libscene_session.z.so
//  - 可独立更新：libabilityms.z.so、libappms.z.so、libbms.z.so

/system/lib64/libappms.z.so 
/system/lib64/libbms.z.so

/system/lib64/platformsdk/libabilityms.z.so
/system/lib64/platformsdk/libscene_session_manager.z.so
/system/lib64/platformsdk/libscene_session.z.so


###编译sh脚本
./build.sh --product-name dayu210 --ccache --gn-args 'allow_sanitize_debug=true treat_warnings_as_errors=false' --fast-rebuild --build-target abilityms -build-target libappm --build-target scene_session_manager --build-target scene_session --build-target libbms

mount -o remount,rw /
cp libappms.z.so libappms.z.so.bk
cp libbms.z.so libbms.z.so.bk
cp libabilityms.z.so libabilityms.z.so.bk
cp libscene_session_manager.z.so libscene_session_manager.z.so.bk
cp libscene_session.z.so libscene_session.z.so.bk

